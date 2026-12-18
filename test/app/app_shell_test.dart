import 'package:chess_paws/app/app_shell.dart';
import 'package:chess_paws/app/router.dart';
import 'package:chess_paws/core/settings/feedback_settings.dart';
import 'package:chess_paws/core/voice/voice_providers.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/progress/profile.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:chess_paws/data/usage/screen_time.dart';
import 'package:chess_paws/data/usage/usage_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fakes.dart';

void main() {
  testWidgets('stored switches reach the players; tracking starts', (
    tester,
  ) async {
    final feedback = TestFeedback();
    final tracker = _FakeTracker();
    final container = ProviderContainer(
      overrides: [
        ...feedback.overrides,
        screenTimeTrackerProvider.overrideWithValue(tracker),
        bootSettingsProvider.overrideWithValue(
          const StoredSettings(sounds: false, voice: false),
        ),
      ],
    );
    addTearDown(container.dispose);
    final repo = container.read(settingsRepositoryProvider);
    await repo.setSounds(kDefaultProfileId, enabled: false);
    await repo.setVoice(kDefaultProfileId, enabled: false);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const AppShell(child: SizedBox()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(container.read(soundsEnabledProvider), isFalse);
    expect(container.read(voiceEnabledProvider), isFalse);
    expect(tracker.running, isTrue);

    await repo.setSounds(kDefaultProfileId, enabled: true);
    await repo.setVoice(kDefaultProfileId, enabled: true);
    await tester.pump(const Duration(milliseconds: 100));
    expect(container.read(soundsEnabledProvider), isTrue);
    expect(container.read(voiceEnabledProvider), isTrue);

    await repo.setVoice(kDefaultProfileId, enabled: false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(container.read(voiceEnabledProvider), isFalse);
  });

  testWidgets('time with a grown-up in charge is not counted', (tester) async {
    final tracker = _FakeTracker();
    Widget page(BuildContext _, GoRouterState _) => const SizedBox();
    final router = GoRouter(
      initialLocation: AppRoutes.welcome,
      routes: [
        GoRoute(
          path: AppRoutes.map,
          builder: page,
          routes: [
            GoRoute(path: 'grown-ups', builder: page),
            GoRoute(path: 'album', builder: page),
          ],
        ),
        GoRoute(path: AppRoutes.welcome, builder: page),
      ],
    );
    addTearDown(router.dispose);
    final container = ProviderContainer(
      overrides: [
        ...TestFeedback().overrides,
        screenTimeTrackerProvider.overrideWithValue(tracker),
        routerProvider.overrideWithValue(router),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: AppShell(
          child: WidgetsApp.router(
            routerConfig: router,
            color: const Color(0xFF000000),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tracker.held, isTrue, reason: 'first launch setup');
    router.go(AppRoutes.map);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tracker.held, isFalse);
    router.go(AppRoutes.grownUps);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tracker.held, isTrue);
    router.pop();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tracker.held, isFalse, reason: 'back on the map');
  });
}

/// Records [start] instead of counting real time (the tracker has its own
/// tests).
class _FakeTracker extends ScreenTimeTracker {
  _FakeTracker()
    : super(
        usage: UsageRepository(_unused),
        settings: SettingsRepository(_unused),
        clock: DateTime.now,
        onBedtime: (_) {},
      );

  static final _unused = AppDatabase.inMemory();

  var _started = false;

  @override
  bool get running => _started;

  @override
  void start() => _started = true;

  @override
  Future<void> stop() async => _started = false;

  bool held = false;

  @override
  void hold({required bool held}) => this.held = held;
}
