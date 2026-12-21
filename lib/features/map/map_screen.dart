import 'dart:async';

import 'package:chess_paws/core/audio/sfx.dart';
import 'package:chess_paws/core/audio/sfx_service.dart';
import 'package:chess_paws/core/config/flags.dart';
import 'package:chess_paws/core/haptics/haptics_service.dart';
import 'package:chess_paws/core/routing/app_routes.dart';
import 'package:chess_paws/core/routing/leaving_pages.dart';
import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/core/voice/voice_lines.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/core/widgets/board_top_bar.dart';
import 'package:chess_paws/core/widgets/forest/forest_palette.dart';
import 'package:chess_paws/core/widgets/forest/round_button.dart';
import 'package:chess_paws/core/widgets/forest/uhu_view.dart';
import 'package:chess_paws/data/content/content_repository.dart';
import 'package:chess_paws/data/daily/daily_quest_repository.dart';
import 'package:chess_paws/data/entitlements/entitlement_service.dart';
import 'package:chess_paws/data/progress/lesson_map.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/rewards/rewards_repository.dart';
import 'package:chess_paws/data/screen_time/screen_time.dart';
import 'package:chess_paws/features/map/debug_menu.dart';
import 'package:chess_paws/features/map/map_guide.dart';
import 'package:chess_paws/features/map/map_layout.dart';
import 'package:chess_paws/features/map/widgets/forest_painters.dart';
import 'package:chess_paws/features/map/widgets/map_actions.dart';
import 'package:chess_paws/features/map/widgets/map_section_view.dart';
import 'package:chess_paws/features/map/widgets/map_uhu.dart';
import 'package:chess_paws/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// What a map that is gone last showed.
class MapMemory {
  MapSnapshot? seen;
}

final mapMemoryProvider = Provider<MapMemory>((ref) => MapMemory());

/// The forest map, the app's home (docs/ux/map.md). Renders the
/// [LessonMap] for the stored age mode; Uhu's voice lives in [MapGuide].
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  /// Delay before the very first greeting (map.md §6).
  static const firstGreetingDelay = Duration(milliseconds: 700);

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen>
    with WidgetsBindingObserver {
  late final MapGuide _guide;
  late final VoiceService _voice;
  late final MapMemory _memory;
  late final ProviderSubscription<bool> _limitSub;
  var _limitReached = false;
  final _scroll = ScrollController();
  StreamSubscription<bool>? _speakingSub;

  // What the child saw when the map was last covered (null: cold start).
  MapSnapshot? _seen;
  LessonMap? _shown;

  // The layout of [_laidOut]: built again only when the map changes.
  LessonMap? _laidOut;
  MapLayout? _layout;
  var _covered = false;
  var _arrivalPending = true;
  var _arrivalGen = 0;
  var _errorSpoken = false;
  var _slowLoad = false;
  Timer? _slowTimer;

  // Presentation state of the current arrival.
  String? _uhuAt;
  Offset? _uhuHopFrom;
  var _uhuHops = 1;
  var _uhuFade = false;
  var _uhuKey = 0;
  String? _popStarsFor;
  Set<String> _waking = const {};
  var _kick = 0;
  var _dozing = false;
  var _speaking = false;
  var _reduced = false;
  var _width = 0.0;

  @override
  void initState() {
    super.initState();
    final voice = _voice = ref.read(voiceServiceProvider);
    _memory = ref.read(mapMemoryProvider);
    // Not `ref.listen`: that one sleeps while the map is covered.
    _limitSub = ref.container.listen(
      screenTimeProvider.select((s) => s.limitReached),
      (_, reached) => _limitReached = reached,
      fireImmediately: true,
    );
    _guide = MapGuide(
      voice: voice,
      onIdlePrompt: () => _update(() => _kick++),
      onDozingChanged: ({required dozing}) => _update(() => _dozing = dozing),
    );
    _speakingSub = voice.speakingChanges.listen((speaking) {
      if (speaking != _speaking) _update(() => _speaking = speaking);
    });
    _slowTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _slowLoad = true);
    });
    WidgetsBinding.instance.addObserver(this);
  }

  var _backgrounded = false;

  /// Voice never plays in the background (D-020): the guide and the
  /// arrival sequence stop when the app is hidden and the idle timers
  /// restart when it is back (and the map is not covered).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.hidden ||
          AppLifecycleState.paused ||
          AppLifecycleState.detached:
        if (_backgrounded) return;
        _backgrounded = true;
        _arrivalGen++;
        _cancelWaits();
        _guide.pause();
      case AppLifecycleState.resumed:
        if (!_backgrounded) return;
        _backgrounded = false;
        if (!_covered) _guide.resume();
      case AppLifecycleState.inactive:
        break;
    }
  }

  /// setState for voice callbacks. The voice streams are synchronous, so a
  /// line can stop while another screen is torn down (tree locked): then
  /// the update waits for the end of the frame.
  void _update(VoidCallback fn) {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(fn);
      });
    } else {
      setState(fn);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = ModalRoute.isCurrentOf(context) ?? true;
    if (current == !_covered) return;
    _covered = !current;
    if (_covered) {
      // A lesson / the playground / a sheet covers the map.
      _arrivalGen++;
      _cancelWaits();
      final shown = _shown;
      _seen = shown == null ? null : MapSnapshot.of(shown);
      _guide.pause();
    } else {
      _arrivalPending = true;
      // While covered, Riverpod paused this screen's providers; reload the
      // progress so the stones show the new result (not during build).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
          ..invalidate(lessonProgressProvider)
          ..invalidate(dailyRecordsProvider)
          ..invalidate(seenRewardsProvider);
        // The day may have changed.
        ref.read(currentDayProvider.notifier).refresh();
      });
      _guide.resume();
    }
  }

  @override
  void dispose() {
    if (_covered) _memory.seen = _seen;
    WidgetsBinding.instance.removeObserver(this);
    _arrivalGen++;
    _cancelWaits();
    // Unsubscribe first: stopping the voice emits "not speaking", and
    // `mounted` is still true here, so the listener would setState.
    unawaited(_speakingSub?.cancel());
    _speakingSub = null;
    _guide.dispose();
    // At the limit, bedtime replaces this covered map and may be speaking
    // already while the map only fades out.
    _limitSub.close();
    if (!(_covered && _limitReached)) _voice.stop();
    _slowTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  // -------------------------------------------------------------------
  // Arrival (map.md §5 "back from lesson", §6 greetings)

  void _scheduleArrival(LessonMap map, MapLayout layout) {
    if (!_arrivalPending || _covered) return;
    _arrivalPending = false;
    final gen = ++_arrivalGen;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && gen == _arrivalGen) {
        unawaited(_arrive(map, layout, gen));
      }
    });
  }

  /// The map straight from content + the database. The providers the
  /// screen watches were paused while a lesson covered the map, so the
  /// arrival must not trust the [LessonMap] the last build saw.
  Future<(LessonMap, StoredSettings)> _fresh() async {
    final settings = await ref
        .read(settingsRepositoryProvider)
        .load(kDefaultProfileId);
    final catalog = await ref.read(contentCatalogProvider.future);
    final progress = await ref
        .read(progressRepositoryProvider)
        .load(kDefaultProfileId);
    final map = buildLessonMap(
      catalog: catalog,
      mode: settings.ageMode,
      progress: progress,
      entitlements: ref.read(entitlementServiceProvider),
    );
    return (map, settings);
  }

  Future<void> _arrive(
    LessonMap built,
    MapLayout builtLayout,
    int gen,
  ) async {
    LessonMap map;
    StoredSettings settings;
    try {
      (map, settings) = await _fresh();
    } on Object catch (e) {
      debugPrint('Map: fresh arrival data failed: ${e.runtimeType}');
      map = built;
      settings = await ref.read(storedSettingsProvider.future);
    }
    if (!mounted || gen != _arrivalGen) return;
    final layout = map.mode == built.mode
        ? builtLayout
        : MapLayout.build(map, MapMetrics.forMode(map.mode));
    var arrival = MapArrival.between(_seen, map);
    _seen = null;
    // Bedtime came between the last result and this map: the stars fly now.
    final before = _memory.seen;
    _memory.seen = null;
    if (arrival.kind == MapArrivalKind.coldStart && before != null) {
      final late = MapArrival.between(before, map);
      if (late.kind == MapArrivalKind.progressed) arrival = late;
    }
    final lines = arrival.lines(greeted: settings.mapGreeted, map: map);
    final target = map.currentLessonId ?? _lastLesson(map);

    Future<bool> wait(Duration d) => _wait(d, gen);

    if (arrival.kind != MapArrivalKind.progressed) {
      setState(() {
        _uhuAt = target;
        _uhuHopFrom = null;
        _uhuFade = false;
        _popStarsFor = null;
        _waking = const {};
      });
      _jumpTo(layout, target);
      switch (arrival.kind) {
        case MapArrivalKind.coldStart:
          if (!await wait(MapScreen.firstGreetingDelay)) return;
          _say(lines);
          if (!settings.mapGreeted) {
            unawaited(
              ref
                  .read(settingsRepositoryProvider)
                  .setMapGreeted(kDefaultProfileId),
            );
          }
        case MapArrivalKind.back:
          _say(lines);
        case MapArrivalKind.modeChanged || MapArrivalKind.progressed:
          _guide.guidance = lines;
      }
      return;
    }

    // Back from a lesson with a new result.
    final played = arrival.playedLessonId;
    setState(() {
      _popStarsFor = played;
      _uhuAt = arrival.hopFrom ?? target;
      _uhuHopFrom = null;
      _uhuFade = false;
      _waking = const {};
    });
    _jumpTo(layout, played ?? target);
    if (!await wait(const Duration(milliseconds: 450))) return;

    if (arrival.wokeChapters.isNotEmpty) {
      ref.read(sfxServiceProvider).play(Sfx.mapWake);
      ref.read(hapticsServiceProvider).play(Haptic.medium);
      setState(() => _waking = arrival.wokeChapters);
      if (!await wait(const Duration(milliseconds: 850))) return;
    }

    final from = arrival.hopFrom;
    if (from != null && target != null && from != target) {
      final sameSection = layout.sectionOf(from) == layout.sectionOf(target);
      final reduced = _reduced;
      final hops = _stoneDistance(map, from, target).clamp(1, 3);
      setState(() {
        _uhuAt = target;
        _uhuKey++;
        _uhuHops = hops;
        _uhuFade = !sameSection || reduced;
        _uhuHopFrom = _uhuFade ? null : _uhuOffset(layout, from, target);
      });
      _animateTo(layout, target);
      final hopTime = _uhuFade
          ? const Duration(milliseconds: 250)
          : Duration(milliseconds: 280 * hops + 50);
      if (!await wait(hopTime)) return;
    }
    _say(lines);
  }

  // Cancellable delay of the arrival sequence (cancelled when covered
  // or disposed).
  final Map<Timer, Completer<bool>> _waits = {};

  Future<bool> _wait(Duration d, int gen) {
    final c = Completer<bool>();
    late final Timer t;
    t = Timer(d, () {
      _waits.remove(t);
      c.complete(mounted && gen == _arrivalGen);
    });
    _waits[t] = c;
    return c.future;
  }

  void _cancelWaits() {
    for (final MapEntry(key: t, value: c) in _waits.entries) {
      t.cancel();
      if (!c.isCompleted) c.complete(false);
    }
    _waits.clear();
  }

  void _say(List<String> lines) {
    _guide.guide(lines);
    // After "a new glade woke up" the instruction is "next" (map.md §6).
    if (lines.length > 1) _guide.guidance = [lines.last];
  }

  static String? _lastLesson(LessonMap map) =>
      map.lessons.isEmpty ? null : map.lessons.last.lessonId;

  static int _stoneDistance(LessonMap map, String a, String b) {
    final ids = [for (final l in map.lessons) l.lessonId];
    return (ids.indexOf(b) - ids.indexOf(a)).abs();
  }

  Offset _uhuOffset(MapLayout layout, String from, String to) {
    final column = _width.clamp(0.0, MapMetrics.maxColumnWidth);
    final a = layout.stoneOf(from);
    final b = layout.stoneOf(to);
    final ay = layout.stoneY(from);
    final by = layout.stoneY(to);
    if (a == null || b == null || ay == null || by == null) {
      return Offset.zero;
    }
    final dx = (MapLayout.uhuX(a.x) - MapLayout.uhuX(b.x)) * column;
    return Offset(dx, by - ay);
  }

  double _offsetFor(MapLayout layout, String? id) {
    final position = _scroll.position;
    return layout.scrollOffsetFor(
      id,
      viewport: position.viewportDimension,
      maxExtent: position.maxScrollExtent,
    );
  }

  void _jumpTo(MapLayout layout, String? id) {
    if (!_scroll.hasClients) return;
    _scroll.jumpTo(_offsetFor(layout, id));
  }

  void _animateTo(MapLayout layout, String? id) {
    if (!_scroll.hasClients) return;
    final offset = _offsetFor(layout, id);
    if (_reduced) {
      _scroll.jumpTo(offset);
    } else {
      unawaited(
        _scroll.animateTo(
          offset,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOutCubic,
        ),
      );
    }
  }

  // -------------------------------------------------------------------
  // Input

  void _feedback(Sfx sfx, Haptic haptic) {
    ref.read(sfxServiceProvider).play(sfx);
    ref.read(hapticsServiceProvider).play(haptic);
  }

  void _onStoneTap(LessonNode node) {
    switch (node.status) {
      case LessonStatus.current ||
          LessonStatus.available ||
          LessonStatus.completed:
        _feedback(Sfx.uiTap, Haptic.light);
        context.go(AppRoutes.lesson(node.lessonId));
      case LessonStatus.premium:
        _feedback(Sfx.mapLocked, Haptic.selection);
        _guide.premiumTapped();
      case LessonStatus.sleeping || LessonStatus.unavailable:
        _feedback(Sfx.mapSleeping, Haptic.selection);
        _guide.sleepingTapped();
    }
  }

  void _onGladeTap(ChapterNode chapter) {
    switch (chapter.status) {
      case ChapterStatus.sleeping:
        _feedback(Sfx.mapSleeping, Haptic.selection);
        _guide.sleepingTapped();
      case ChapterStatus.premium:
        _feedback(Sfx.mapLocked, Haptic.selection);
        _guide.premiumTapped();
      case ChapterStatus.open || ChapterStatus.completed:
        _guide.touch();
    }
  }

  /// Opens the current lesson, the same as tapping the bouncing stone.
  void _continue() {
    final id = _shown?.currentLessonId;
    if (id == null) return;
    _feedback(Sfx.uiTap, Haptic.light);
    context.go(AppRoutes.lesson(id));
  }

  void _repeat() {
    _feedback(Sfx.uiTap, Haptic.light);
    _guide.repeat();
  }

  void _home(MapLayout? layout) {
    _feedback(Sfx.uiTap, Haptic.light);
    final map = _shown;
    if (layout == null || map == null) return;
    _animateTo(layout, map.currentLessonId ?? _lastLesson(map));
  }

  void _retry() {
    _errorSpoken = false;
    ref
      ..invalidate(contentCatalogProvider)
      ..invalidate(lessonProgressProvider);
  }

  // -------------------------------------------------------------------
  // Build

  @override
  Widget build(BuildContext context) {
    _reduced = MediaQuery.disableAnimationsOf(context);
    _width = MediaQuery.sizeOf(context).width;
    final l10n = AppLocalizations.of(context);
    final settingsAsync = ref.watch(storedSettingsProvider);
    // Watched here, not in the lazy item builder (R5).
    final voiceLines = ref.watch(voiceLinesProvider).value;
    final mode = settingsAsync.value?.ageMode;
    final mapAsync = mode == null ? null : ref.watch(lessonMapProvider(mode));
    final ageMode = mode ?? AgeMode.junior;

    final map = mapAsync?.value;
    final failed =
        settingsAsync.hasError ||
        (mapAsync != null && mapAsync.hasError && map == null) ||
        (map != null && map.chapters.isEmpty);

    MapLayout? layout;
    Widget body;
    if (failed) {
      body = _ErrorView(mode: ageMode, onRetry: _retry);
      if (!_errorSpoken && !_covered) {
        _errorSpoken = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _guide.guide(const [MapVoiceKeys.oops]);
        });
      }
    } else if (map == null) {
      body = _LoadingView(mode: ageMode, thinking: _slowLoad);
    } else {
      _slowTimer?.cancel();
      _errorSpoken = false;
      if (_shown?.mode != map.mode && _shown != null && !_covered) {
        // Age mode switched while visible: jump to the new current stone.
        _seen = MapSnapshot.of(_shown!);
        _arrivalPending = true;
      }
      _shown = map;
      final built = identical(_laidOut, map) ? _layout : null;
      layout = built ?? MapLayout.build(map, MapMetrics.forMode(map.mode));
      _laidOut = map;
      _layout = layout;
      _scheduleArrival(map, layout);
      body = _MapList(
        layout: layout,
        controller: _scroll,
        sectionBuilder: (section, index, width) =>
            _section(context, layout!, section, index, width, voiceLines),
        allDone: map.allCompleted,
      );
    }

    return CalmAfterLeaving(
      child: Scaffold(
        backgroundColor: ForestPalette.meadow,
        body: Semantics(
          label: l10n.mapSemanticsLabel,
          container: true,
          explicitChildNodes: true,
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => _guide.touch(),
            // The map is visible only between the top bar and the shelf, so no
            // button ever covers a stone, Uhu or a sign.
            child: Column(
              children: [
                SafeArea(
                  bottom: false,
                  child: BoardTopBar(
                    ageMode: ageMode,
                    homeHint: l10n.mapGoToUhu,
                    onHome: () => _home(layout),
                    onRepeat: _repeat,
                    center: Center(child: _GrownUpsButton(mode: ageMode)),
                  ),
                ),
                Expanded(
                  child: Stack(
                    key: const ValueKey('map-viewport'),
                    children: [
                      Positioned.fill(child: body),
                      const Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        height: 16,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  ForestPalette.meadow,
                                  Color(0x00C9DC9C),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Narrow and at the right edge: stones, Uhu and glades
                      // never reach that far (map.md §8).
                      if (kShowPlayground)
                        const Positioned(
                          right: 0,
                          bottom: 8,
                          child: DebugMenuButton(),
                        ),
                    ],
                  ),
                ),
                MapShelf(
                  mode: ageMode,
                  // Unknown age mode: not yet, so the shelf does not jump.
                  showPlay: mode != null,
                  animal: settingsAsync.value?.animal,
                  loading: map == null && !failed,
                  onContinue: map?.currentLessonId == null ? null : _continue,
                  onDailySleeping: () {
                    _feedback(Sfx.mapSleeping, Haptic.selection);
                    // The line points at the bouncing stone.
                    if (_shown?.currentLessonId != null) {
                      _guide.dailySleepingTapped();
                    }
                  },
                  onOpen: (route) {
                    _feedback(Sfx.uiTap, Haptic.light);
                    context.go(route);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(
    BuildContext context,
    MapLayout layout,
    MapSection section,
    int index,
    double width,
    VoiceLines? lines,
  ) {
    final l10n = AppLocalizations.of(context);
    final chapter = section.chapter;
    final lang = Localizations.localeOf(context).languageCode;
    final title = lines?.text(chapter.chapter.titleVoiceKey, lang) ?? '';
    final label = switch (chapter.status) {
      ChapterStatus.sleeping => l10n.mapChapterSleeping(chapter.number, title),
      ChapterStatus.premium => l10n.mapChapterPremium(chapter.number, title),
      ChapterStatus.open ||
      ChapterStatus.completed => l10n.mapChapter(chapter.number, title),
    };
    final uhuAt = _uhuAt;
    final m = layout.metrics;
    final hasUhu =
        uhuAt != null && section.stones.any((s) => s.node.lessonId == uhuAt);
    return MapSectionView(
      key: ValueKey('section-${chapter.chapter.id}'),
      section: section,
      index: index,
      layout: layout,
      width: width,
      gladeLabel: label,
      title: m.showSigns && title.isNotEmpty ? title : null,
      onStoneTap: _onStoneTap,
      onGladeTap: () => _onGladeTap(chapter),
      kick: _kick,
      popStarsFor: _popStarsFor,
      waking: _waking.contains(chapter.chapter.id),
      uhu: hasUhu
          ? UhuPlacement(
              lessonId: uhuAt,
              child: MapUhu(
                key: ValueKey('uhu-$_uhuKey'),
                size: m.uhuSize,
                speaking: _speaking,
                dozing: _dozing,
                label: l10n.repeatButtonLabel,
                onTap: _repeat,
                hopFrom: _uhuHopFrom,
                hops: _uhuHops,
                fadeIn: _uhuFade,
                onHop: () => _feedback(Sfx.mapHop, Haptic.light),
              ),
            )
          : null,
    );
  }
}

/// The reversed lazy list: chapter 1 at the bottom, the top cap last.
class _MapList extends StatelessWidget {
  const _MapList({
    required this.layout,
    required this.controller,
    required this.sectionBuilder,
    required this.allDone,
  });

  final MapLayout layout;
  final ScrollController controller;
  final Widget Function(MapSection section, int index, double width)
  sectionBuilder;
  final bool allDone;

  @override
  Widget build(BuildContext context) {
    final sections = layout.sections;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final column = width.clamp(0.0, MapMetrics.maxColumnWidth);
        return ListView.builder(
          key: const ValueKey('map-list'),
          controller: controller,
          reverse: true,
          padding: const EdgeInsets.only(bottom: MapMetrics.bottomPadding),
          itemCount: sections.length + 1,
          itemExtentBuilder: (index, _) => index < sections.length
              ? sections[index].height
              : MapMetrics.topCapHeight,
          itemBuilder: (context, index) {
            if (index == sections.length) {
              return ExcludeSemantics(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: TopCapPainter(
                      bright: allDone,
                      frame: SectionFrame(
                        columnLeft: (width - column) / 2,
                        columnWidth: column,
                        bottom: layout.sectionsHeight,
                        height: MapMetrics.topCapHeight,
                      ),
                      pathPoints: layout.pathPoints,
                      pathWidth: layout.metrics.pathWidth,
                    ),
                  ),
                ),
              );
            }
            return RepaintBoundary(
              child: sectionBuilder(sections[index], index, width),
            );
          },
        );
      },
    );
  }
}

/// Meadow + Uhu while content loads (map.md §7). No spinner, no text.
class _LoadingView extends StatelessWidget {
  const _LoadingView({required this.mode, required this.thinking});

  final AgeMode mode;
  final bool thinking;

  @override
  Widget build(BuildContext context) => Center(
    child: UhuView(
      size: mode == AgeMode.toddler ? 128 : 112,
      thinking: thinking,
    ),
  );
}

/// Uhu with a leaf on his head and one round retry button (map.md §7).
class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.mode, required this.onRetry});

  final AgeMode mode;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final toddler = mode == AgeMode.toddler;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 160,
              height: 150,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  UhuView(size: 128),
                  Positioned(
                    left: 44,
                    top: -6,
                    width: 36,
                    height: 22,
                    child: CustomPaint(painter: _LeafPainter()),
                  ),
                ],
              ),
            ),
            if (!toddler) ...[
              const SizedBox(height: 12),
              Text(
                l10n.contentLoadError,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: ForestPalette.ink,
                ),
              ),
            ],
            const SizedBox(height: 20),
            RoundButton(
              key: const ValueKey('map-retry'),
              diameter: toddler ? 96 : 72,
              label: l10n.retryButtonLabel,
              fill: ForestPalette.playGreen,
              onPressed: onRetry,
              child: const Icon(
                Icons.refresh_rounded,
                color: Colors.white,
                size: 40,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the parent area; the parental gate is the first thing there.
class _GrownUpsButton extends StatelessWidget {
  const _GrownUpsButton({required this.mode});

  final AgeMode mode;

  @override
  Widget build(BuildContext context) {
    final size = mode.minTapTarget;
    return IconButton.filledTonal(
      key: const ValueKey('map-grown-ups'),
      style: IconButton.styleFrom(
        minimumSize: Size.square(size),
        fixedSize: Size.square(size),
      ),
      iconSize: size * 0.55,
      tooltip: AppLocalizations.of(context).grownUpsTitle,
      onPressed: () => context.go(AppRoutes.grownUps),
      icon: const Icon(Icons.escalator_warning_rounded),
    );
  }
}

class _LeafPainter extends CustomPainter {
  const _LeafPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height / 2)
      ..quadraticBezierTo(
        size.width / 2,
        -size.height / 2,
        size.width,
        size.height / 2,
      )
      ..quadraticBezierTo(size.width / 2, size.height * 1.5, 0, size.height / 2)
      ..close();
    canvas
      ..drawPath(path, Paint()..color = ForestPalette.leafLight)
      ..drawPath(
        path,
        Paint()
          ..color = ForestPalette.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
  }

  @override
  bool shouldRepaint(_LeafPainter oldDelegate) => false;
}
