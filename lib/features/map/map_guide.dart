import 'dart:async';

import 'package:chess_paws/core/voice/voice_service.dart';
import 'package:chess_paws/data/progress/lesson_map.dart';

/// Voice keys of the map (docs/ux/map.md §6, mapped per §13).
abstract final class MapVoiceKeys {
  static const greetingFirst = 'uhu.map.greeting.first';
  static const greetingBack = 'uhu.map.greeting.back';
  static const next = 'uhu.map.next';
  static const chapterOpen = 'uhu.map.chapter_open';
  static const allDone = 'uhu.map.all_done';
  static const idle = 'uhu.map.idle';
  static const locked = 'uhu.map.lesson.locked';
  static const askGrownUp = 'uhu.map.ask_grown_up';
  static const oops = 'uhu.common.oops';
  static const dailySleeping = 'uhu.daily.sleeping';
}

/// Creates timers (injectable for tests).
typedef MapTimerFactory = Timer Function(Duration d, void Function() f);

/// Uhu's voice on the map: guidance lines, Repeat, idle prompts and the
/// throttled "sleeping" / "ask a grown-up" feedback (map.md §6). Pure Dart.
class MapGuide {
  MapGuide({
    required VoiceService voice,
    required this.onIdlePrompt,
    required this.onDozingChanged,
    MapTimerFactory? timer,
    DateTime Function()? now,
  }) : _voice = voice,
       _timer = timer ?? Timer.new,
       _now = now ?? DateTime.now {
    _sub = _voice.speakingChanges.listen(_onSpeaking);
  }

  /// No touch for this long after a line ended → `uhu.map.idle`.
  static const firstIdle = Duration(seconds: 15);

  /// Then once more after this long; afterwards silence (Uhu dozes).
  static const secondIdle = Duration(seconds: 30);

  /// Locked feedback plays at most once per this window.
  static const feedbackWindow = Duration(seconds: 10);

  final VoiceService _voice;
  final MapTimerFactory _timer;
  final DateTime Function() _now;

  /// Called with each idle prompt (the current stone bounces bigger).
  final void Function() onIdlePrompt;

  /// Uhu dozes (`true`) / wakes up.
  final void Function({required bool dozing}) onDozingChanged;

  late final StreamSubscription<bool> _sub;

  /// The Repeat target (`null` before the first line → `uhu.map.idle`).
  List<String>? guidance;
  Timer? _idle;
  var _idleStage = 0;
  var _dozing = false;
  var _active = false;
  var _disposed = false;
  final _saidAt = <String, DateTime>{};

  /// Whether Uhu dozes.
  bool get dozing => _dozing;

  /// The map is visible and in charge of the voice.
  bool get active => _active;

  /// Says guidance [keys] and makes them the Repeat target.
  void guide(List<String> keys) {
    if (_disposed) return;
    _active = true;
    guidance = keys;
    _resetIdle();
    unawaited(_voice.say(keys));
  }

  /// Repeat button / tap on Uhu: the current guidance (else `idle`).
  void repeat() {
    if (_disposed) return;
    _active = true;
    _resetIdle();
    unawaited(_voice.say(guidance ?? const [MapVoiceKeys.idle]));
  }

  /// A sleeping stone or glade was tapped.
  void sleepingTapped() => _feedback(MapVoiceKeys.locked);

  /// A premium stone or glade was tapped.
  void premiumTapped() => _feedback(MapVoiceKeys.askGrownUp);

  /// The daily quest button was tapped while there is no quest.
  void dailySleepingTapped() => _feedback(MapVoiceKeys.dailySleeping);

  void _feedback(String key) {
    if (_disposed) return;
    _resetIdle();
    final now = _now();
    final last = _saidAt[key];
    if (last != null && now.difference(last) < feedbackWindow) return;
    _saidAt[key] = now;
    unawaited(_voice.say([key], kind: VoiceLineKind.feedback));
  }

  /// Any touch on the map: idle help starts over, Uhu wakes.
  void touch() {
    if (_disposed) return;
    _resetIdle();
  }

  /// The map is covered (lesson, playground): voice stops, timers stop.
  void pause() {
    if (_disposed) return;
    _active = false;
    _idle?.cancel();
    _voice.stop();
  }

  /// The map is visible again; idle help starts from zero.
  void resume() {
    if (_disposed) return;
    _active = true;
    _resetIdle();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _idle?.cancel();
    unawaited(_sub.cancel());
  }

  void _resetIdle() {
    _idleStage = 0;
    _setDozing(false);
    _arm();
  }

  void _setDozing(bool value) {
    if (_dozing == value) return;
    _dozing = value;
    onDozingChanged(dozing: value);
  }

  void _onSpeaking(bool speaking) {
    if (_disposed) return;
    if (speaking) {
      _idle?.cancel();
    } else {
      _arm();
    }
  }

  void _arm() {
    _idle?.cancel();
    if (!_active || _voice.isSpeaking || _idleStage >= 2) return;
    final wait = _idleStage == 0 ? firstIdle : secondIdle;
    _idle = _timer(wait, _onIdle);
  }

  void _onIdle() {
    if (_disposed || !_active) return;
    _idleStage++;
    if (_idleStage >= 2) {
      // After the second prompt Uhu goes quiet and dozes.
      unawaited(
        _voice.say(const [MapVoiceKeys.idle], remember: false).then((_) {
          if (!_disposed && _idleStage >= 2) _setDozing(true);
        }),
      );
    } else {
      unawaited(_voice.say(const [MapVoiceKeys.idle], remember: false));
    }
    onIdlePrompt();
  }
}

/// How the map was reached, derived by comparing what the child saw last
/// with the current map (map.md §5 "back from lesson", §6).
enum MapArrivalKind {
  /// First open in this app run.
  coldStart,

  /// Back without new results (Home mid-lesson, Playground).
  back,

  /// A lesson result changed: stars pop, Uhu hops, maybe a glade wakes.
  progressed,

  /// The age mode changed (debug sheet / parent zone): silent jump.
  modeChanged,
}

/// What the map last showed (taken when it was covered).
final class MapSnapshot {
  const MapSnapshot({
    required this.map,
    required this.currentLessonId,
    required this.stars,
    required this.awakeChapters,
    required this.allCompleted,
  });

  factory MapSnapshot.of(LessonMap map) => MapSnapshot(
    map: map,
    currentLessonId: map.currentLessonId,
    stars: {
      for (final l in map.lessons)
        if (l.stars != null) l.lessonId: l.stars!,
    },
    awakeChapters: {
      for (final c in map.chapters)
        if (c.status != ChapterStatus.sleeping) c.chapter.id,
    },
    allCompleted: map.allCompleted,
  );

  final LessonMap map;
  final String? currentLessonId;
  final Map<String, int> stars;
  final Set<String> awakeChapters;
  final bool allCompleted;
}

/// The diff between a [MapSnapshot] and the map now.
final class MapArrival {
  const MapArrival({
    required this.kind,
    this.playedLessonId,
    this.hopFrom,
    this.wokeChapters = const {},
    this.newlyAllDone = false,
  });

  /// Compares [before] (`null` on a cold start) with [now].
  factory MapArrival.between(MapSnapshot? before, LessonMap now) {
    if (before == null) return const MapArrival(kind: MapArrivalKind.coldStart);
    if (before.map.mode != now.mode) {
      return const MapArrival(kind: MapArrivalKind.modeChanged);
    }
    final after = MapSnapshot.of(now);
    String? played;
    for (final MapEntry(key: id, value: stars) in after.stars.entries) {
      if (before.stars[id] != stars) {
        played = id;
        break;
      }
    }
    if (played == null) return const MapArrival(kind: MapArrivalKind.back);
    final hopFrom = before.currentLessonId != after.currentLessonId
        ? before.currentLessonId
        : null;
    return MapArrival(
      kind: MapArrivalKind.progressed,
      playedLessonId: played,
      hopFrom: hopFrom,
      wokeChapters: after.awakeChapters.difference(before.awakeChapters),
      newlyAllDone: after.allCompleted && !before.allCompleted,
    );
  }

  final MapArrivalKind kind;

  /// The lesson whose stars changed (stars pop in).
  final String? playedLessonId;

  /// Uhu's previous stone if the current stone moved.
  final String? hopFrom;

  /// Chapters that just woke up.
  final Set<String> wokeChapters;

  /// The last lesson of the path was just completed.
  final bool newlyAllDone;

  /// The guidance to say after the arrival animation (map.md §6).
  List<String> lines({required bool greeted, required LessonMap map}) {
    if (map.allCompleted) return const [MapVoiceKeys.allDone];
    return switch (kind) {
      MapArrivalKind.coldStart => [
        if (greeted) MapVoiceKeys.greetingBack else MapVoiceKeys.greetingFirst,
      ],
      MapArrivalKind.back => const [MapVoiceKeys.greetingBack],
      MapArrivalKind.modeChanged => const [MapVoiceKeys.idle],
      MapArrivalKind.progressed when wokeChapters.isNotEmpty => const [
        MapVoiceKeys.chapterOpen,
        MapVoiceKeys.next,
      ],
      MapArrivalKind.progressed => const [MapVoiceKeys.next],
    };
  }
}
