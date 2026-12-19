import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var tts: ChessPawsTts?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ChessPawsTts") {
      tts = ChessPawsTts(messenger: registrar.messenger())
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ChessPawsCover") {
      ScreenCover.shared.listen(on: registrar.messenger())
    }
  }
}

/// Uhu's text-to-speech fallback (D-008) on `AVSpeechSynthesizer`, exposed on
/// the `chess_paws/tts` channel (Dart: `MethodChannelTtsBackend`).
///
/// - Only speaks with a voice of the requested language; never another one
///   (D-017). `isLanguageAvailable` is false when no such voice is installed.
/// - Never touches `AVAudioSession`: the Dart `AudioSessionCoordinator` owns
///   it (playback + mixWithOthers + duckOthers while Uhu speaks).
/// - On-device only: no network, no analytics.
final class ChessPawsTts: NSObject, AVSpeechSynthesizerDelegate {
  private let synthesizer = AVSpeechSynthesizer()
  private let channel: FlutterMethodChannel
  private var pending: FlutterResult?
  private var pendingUtterance: AVSpeechUtterance?

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "chess_paws/tts", binaryMessenger: messenger)
    super.init()
    synthesizer.delegate = self
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
  }

  private func voice(for language: String) -> AVSpeechSynthesisVoice? {
    let prefix = language.lowercased()
    let voices = AVSpeechSynthesisVoice.speechVoices().filter {
      let code = $0.language.lowercased()
      return code == prefix || code.hasPrefix(prefix + "-")
    }
    // Prefer the best installed quality (enhanced / premium).
    return voices.max { $0.quality.rawValue < $1.quality.rawValue }
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    switch call.method {
    case "isLanguageAvailable":
      let language = args?["language"] as? String ?? ""
      result(voice(for: language) != nil)
    case "speak":
      let text = args?["text"] as? String ?? ""
      let language = args?["language"] as? String ?? ""
      finish(false)
      if synthesizer.isSpeaking {
        synthesizer.stopSpeaking(at: .immediate)
      }
      guard !text.isEmpty, let voice = voice(for: language) else {
        result(false)
        return
      }
      let utterance = AVSpeechUtterance(string: text)
      utterance.voice = voice
      // A little slower than default: the listeners are small children.
      utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.9
      pending = result
      pendingUtterance = utterance
      synthesizer.speak(utterance)
    case "stop":
      finish(false)
      synthesizer.stopSpeaking(at: .immediate)
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func finish(_ ok: Bool, for utterance: AVSpeechUtterance? = nil) {
    if let utterance = utterance, utterance !== pendingUtterance { return }
    let callback = pending
    pending = nil
    pendingUtterance = nil
    callback?(ok)
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
    finish(true, for: utterance)
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
    finish(false, for: utterance)
  }
}
