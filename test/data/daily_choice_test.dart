import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/core/utils/calendar_day.dart';
import 'package:chess_paws/data/content/daily_content.dart';
import 'package:chess_paws/data/daily/daily_choice.dart';
import 'package:flutter_test/flutter_test.dart';

const _entries = [
  DailyEntry(levelId: 'a', ageModes: {AgeMode.toddler}),
  DailyEntry(levelId: 'b', ageModes: {AgeMode.toddler}, requires: {'l1'}),
  DailyEntry(levelId: 'c', ageModes: {AgeMode.toddler}, requires: {'l1', 'l2'}),
  DailyEntry(levelId: 'j', ageModes: {AgeMode.junior}),
];

String? _choose(
  String day, {
  AgeMode mode = AgeMode.toddler,
  Set<String> lessons = const {'l1', 'l2'},
  List<DailyRecord> history = const [],
}) => chooseDailyQuest(
  day: day,
  mode: mode,
  entries: _entries,
  completedLessons: lessons,
  history: history,
)?.levelId;

DailyRecord _done(String day, String level) =>
    DailyRecord(day: day, levelId: level, completedAt: DateTime(2026));

DailyRecord _skipped(String day, String level) =>
    DailyRecord(day: day, levelId: level);

String _day(int offset) => calendarDay(DateTime(2026, 3, 1 + offset, 12));

void main() {
  test('calendarDay uses local time and pads', () {
    expect(calendarDay(DateTime(2026, 3, 5, 23, 59, 59)), '2026-03-05');
    expect(calendarDay(DateTime(2026, 3, 6)), '2026-03-06');
    final local = DateTime(2026, 12, 31, 23, 30);
    expect(calendarDay(local.toUtc()), '2026-12-31');
  });

  test('day numbers grow by one, also over clock changes and leap days', () {
    for (final (a, b) in [
      ('2026-03-28', '2026-03-29'),
      ('2026-03-29', '2026-03-30'),
      ('2026-10-25', '2026-10-26'),
      ('2026-11-01', '2026-11-02'),
      ('2028-02-28', '2028-02-29'),
      ('2026-12-31', '2027-01-01'),
    ]) {
      expect(calendarDayNumber(b) - calendarDayNumber(a), 1, reason: '$a $b');
    }
  });

  test('the same input gives the same quest', () {
    for (var i = 0; i < 10; i++) {
      expect(_choose(_day(i)), _choose(_day(i)));
    }
  });

  test('only levels whose lessons are completed', () {
    for (var i = 0; i < 6; i++) {
      expect(_choose(_day(i), lessons: {}), 'a');
      expect(_choose(_day(i), lessons: {'l2'}), 'a');
      expect(_choose(_day(i), lessons: {'l1'}), isIn(['a', 'b']));
    }
  });

  test('only levels of the age mode; none fitting gives null', () {
    expect(_choose(_day(0), mode: AgeMode.junior), 'j');
    expect(
      chooseDailyQuest(
        day: _day(0),
        mode: AgeMode.junior,
        entries: _entries.take(3).toList(),
        completedLessons: {'l1', 'l2'},
        history: const [],
      ),
      isNull,
    );
  });

  for (final (name, record) in [
    ('played', _done),
    ('skipped', _skipped),
  ]) {
    test('every quest $name: the whole pool, then the same round', () {
      final history = <DailyRecord>[];
      final offered = <String>[];
      for (var i = 0; i < 9; i++) {
        final level = _choose(_day(i), history: history)!;
        offered.add(level);
        history.add(record(_day(i), level));
      }
      final round = offered.take(3).toList();
      expect(round.toSet(), {'a', 'b', 'c'});
      expect(offered, [...round, ...round, ...round]);
    });
  }

  test('a level that becomes available later goes first', () {
    final history = [_skipped(_day(0), 'a'), _done(_day(1), 'b')];
    expect(_choose(_day(2), lessons: {'l1'}, history: history), 'a');
    expect(_choose(_day(2), history: history), 'c');
  });

  test('a skipped quest returns next day only if it is the only one', () {
    final history = [_skipped(_day(0), 'a')];
    expect(_choose(_day(1), lessons: {}, history: history), 'a');
    expect(_choose(_day(1), lessons: {'l1'}, history: history), 'b');
  });

  test("today's own row does not change today's choice", () {
    final history = [_skipped(_day(0), 'a'), _skipped(_day(1), 'b')];
    final level = _choose(_day(2), history: history)!;
    for (final record in [_done, _skipped]) {
      expect(
        _choose(_day(2), history: [...history, record(_day(2), level)]),
        level,
      );
    }
  });

  test('clock moved back: later days do not block a level for long', () {
    final history = [
      _done('2031-01-01', 'a'),
      _done(_day(0), 'b'),
      _done(_day(1), 'c'),
    ];
    expect(_choose(_day(2), history: history), 'a');
    final next = [...history, _done(_day(2), 'a')];
    expect(_choose(_day(3), history: next), 'b');
  });
}
