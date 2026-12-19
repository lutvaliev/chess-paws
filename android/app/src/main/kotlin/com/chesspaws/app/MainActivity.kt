package com.chesspaws.app

import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.speech.tts.Voice
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity() {
    private var tts: ChessPawsTts? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // No picture of the app in the recents list: it could show the parent
        // zone or the nickname (D-027). Before Android 13 only FLAG_SECURE
        // could do this, and it would forbid screenshots too.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            setRecentsScreenshotEnabled(false)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        tts = ChessPawsTts(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun onDestroy() {
        tts?.dispose()
        tts = null
        super.onDestroy()
    }
}

/**
 * Uhu's text-to-speech fallback (D-008) on the system TextToSpeech engine,
 * exposed on the `chess_paws/tts` channel (Dart: MethodChannelTtsBackend).
 *
 * Only speaks when the requested language is available; never another one
 * (D-017). Requests a transient "may duck" audio focus while speaking.
 *
 * Offline only (D-020): speaks only with an installed voice that needs no
 * network (`isNetworkConnectionRequired == false`, not
 * `KEY_FEATURE_NOT_INSTALLED`), asks for embedded synthesis, and prefers
 * the Google engine when it is installed. Never triggers a TTS data
 * install. No offline voice → `isLanguageAvailable` is false and Dart
 * shows the silent visual hint. No analytics.
 */
class ChessPawsTts(context: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "chess_paws/tts")
    private val main = Handler(Looper.getMainLooper())
    private val audioManager =
        context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val attributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_MEDIA)
        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
        .build()
    private val focusRequest: AudioFocusRequest? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
                .setAudioAttributes(attributes)
                .build()
        } else {
            null
        }
    private var ready: Boolean? = null
    private val waiting = mutableListOf<() -> Unit>()
    private val pending = HashMap<String, MethodChannel.Result>()
    private var nextId = 0

    /** Bumped by every stop: a speak queued before TTS init finished is dropped. */
    private var generation = 0
    private val engine: TextToSpeech = TextToSpeech(
        context,
        { status ->
            main.post {
                ready = status == TextToSpeech.SUCCESS
                waiting.forEach { it() }
                waiting.clear()
            }
        },
        preferredEngine(context),
    )

    init {
        channel.setMethodCallHandler(this)
        engine.setAudioAttributes(attributes)
        engine.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(utteranceId: String?) {}

            override fun onDone(utteranceId: String?) {
                main.post { finish(utteranceId, true) }
            }

            @Deprecated("Deprecated in Java")
            override fun onError(utteranceId: String?) {
                main.post { finish(utteranceId, false) }
            }

            override fun onStop(utteranceId: String?, interrupted: Boolean) {
                main.post { finish(utteranceId, false) }
            }
        })
    }

    private fun whenReady(block: () -> Unit) {
        if (ready != null) block() else waiting.add(block)
    }

    private fun available(language: String): Boolean = offlineVoice(language) != null

    /**
     * An installed voice for [language] that synthesizes on the device, or
     * null. Prefers higher quality, then lower latency.
     */
    private fun offlineVoice(language: String): Voice? {
        if (ready != true || language.isEmpty()) return null
        val wanted = Locale(language).language
        val voices: Set<Voice> = try {
            engine.voices ?: emptySet()
        } catch (e: Exception) {
            emptySet()
        }
        return voices
            .filter { v ->
                v.locale.language == wanted &&
                    !v.isNetworkConnectionRequired &&
                    !v.features.contains(TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED)
            }
            .sortedWith(compareByDescending<Voice> { it.quality }.thenBy { it.latency })
            .firstOrNull()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isLanguageAvailable" -> {
                val language = call.argument<String>("language") ?: ""
                whenReady { result.success(available(language)) }
            }
            "speak" -> {
                val text = call.argument<String>("text") ?: ""
                val language = call.argument<String>("language") ?: ""
                val requested = generation
                whenReady {
                    if (requested != generation) {
                        result.success(false)
                    } else {
                        speak(text, language, result)
                    }
                }
            }
            "stop" -> {
                generation++
                engine.stop()
                finishAll()
                abandonFocus()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun speak(text: String, language: String, result: MethodChannel.Result) {
        finishAll()
        val voice = offlineVoice(language)
        if (text.isEmpty() || voice == null || engine.setVoice(voice) != TextToSpeech.SUCCESS) {
            result.success(false)
            return
        }
        val id = "uhu-${nextId++}"
        pending[id] = result
        requestFocus()
        if (engine.speak(text, TextToSpeech.QUEUE_FLUSH, offlineParams(), id) != TextToSpeech.SUCCESS) {
            finish(id, false)
        }
    }

    private fun finish(id: String?, ok: Boolean) {
        val result = pending.remove(id ?: return) ?: return
        result.success(ok)
        if (pending.isEmpty()) abandonFocus()
    }

    private fun finishAll() {
        val all = pending.values.toList()
        pending.clear()
        all.forEach { it.success(false) }
    }

    private fun requestFocus() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            audioManager.requestAudioFocus(focusRequest!!)
        } else {
            @Suppress("DEPRECATION")
            audioManager.requestAudioFocus(
                null,
                AudioManager.STREAM_MUSIC,
                AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK,
            )
        }
    }

    private fun abandonFocus() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            audioManager.abandonAudioFocusRequest(focusRequest!!)
        } else {
            @Suppress("DEPRECATION")
            audioManager.abandonAudioFocus(null)
        }
    }

    /** Asks the engine for on-device synthesis only (D-020). */
    @Suppress("DEPRECATION")
    private fun offlineParams(): Bundle = Bundle().apply {
        putString(TextToSpeech.Engine.KEY_FEATURE_NETWORK_SYNTHESIS, "false")
        putString(TextToSpeech.Engine.KEY_FEATURE_EMBEDDED_SYNTHESIS, "true")
    }

    fun dispose() {
        finishAll()
        channel.setMethodCallHandler(null)
        engine.stop()
        engine.shutdown()
    }
}

private const val GOOGLE_TTS = "com.google.android.tts"

/**
 * The Google TTS engine when it is installed (best offline voices), else
 * null = the system default engine. Visible through the TTS_SERVICE
 * `<queries>` entry in the manifest.
 */
private fun preferredEngine(context: Context): String? {
    val services = try {
        context.packageManager.queryIntentServices(
            Intent(TextToSpeech.Engine.INTENT_ACTION_TTS_SERVICE),
            0,
        )
    } catch (e: Exception) {
        emptyList()
    }
    return if (services.any { it.serviceInfo?.packageName == GOOGLE_TTS }) GOOGLE_TTS else null
}
