import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The local calendar day of [time] as `YYYY-MM-DD`.
String calendarDay(DateTime time) {
  final t = time.toLocal();
  final month = '${t.month}'.padLeft(2, '0');
  final day = '${t.day}'.padLeft(2, '0');
  return '${'${t.year}'.padLeft(4, '0')}-$month-$day';
}

/// Days from 1970-01-01 to [day] (`YYYY-MM-DD`). Counted in UTC, so a
/// 23- or 25-hour day never shifts it.
int calendarDayNumber(String day) =>
    DateTime.parse('${day}T00:00:00Z').millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;

/// The inverse of [calendarDayNumber].
String calendarDayFromNumber(int number) => DateTime.fromMillisecondsSinceEpoch(
  number * Duration.millisecondsPerDay,
  isUtc: true,
).toIso8601String().substring(0, 10);

/// The device clock; replaced in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Today as `YYYY-MM-DD`. Updates when the app resumes; a screen that is
/// shown again calls [CurrentDay.refresh].
final currentDayProvider = NotifierProvider<CurrentDay, String>(
  CurrentDay.new,
);

class CurrentDay extends Notifier<String> {
  @override
  String build() {
    final lifecycle = AppLifecycleListener(onResume: refresh);
    ref.onDispose(lifecycle.dispose);
    return calendarDay(ref.watch(clockProvider)());
  }

  /// Reads the clock again. Listeners hear about it only on a new day.
  void refresh() => state = calendarDay(ref.read(clockProvider)());
}
