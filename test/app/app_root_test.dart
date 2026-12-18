import 'package:chess_paws/app/app_root.dart';
import 'package:chess_paws/core/routing/app_restart.dart';
import 'package:chess_paws/data/db/app_database.dart';
import 'package:chess_paws/data/progress/settings_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a restart reloads settings and replaces every provider', (
    tester,
  ) async {
    final db = AppDatabase.inMemory();
    var loads = 0;
    final seen = <(Object?, StoredSettings?)>[];
    final counter = Provider<Object>((ref) => Object());
    await tester.pumpWidget(
      AppRoot(
        db: db,
        boot: const StoredSettings(onboarded: true),
        loadBoot: (_) async {
          loads++;
          return null;
        },
        child: Consumer(
          builder: (context, ref, _) {
            seen.add((ref.watch(counter), ref.watch(bootSettingsProvider)));
            return const SizedBox();
          },
        ),
      ),
    );
    expect(seen.single.$2?.onboarded, isTrue);
    final context = tester.element(find.byType(SizedBox));
    final restart = ProviderScope.containerOf(context).read(appRestartProvider);
    await tester.runAsync(() async => restart!());
    await tester.pump();
    expect(loads, 1);
    expect(seen.last.$2, isNull, reason: 'freshly loaded settings');
    expect(seen.last.$1, isNot(same(seen.first.$1)), reason: 'new providers');
  });
}
