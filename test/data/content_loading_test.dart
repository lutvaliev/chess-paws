import 'dart:convert';
import 'dart:io';

import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_parser.dart';
import 'package:chess_paws/data/content/content_repository.dart';
import 'package:chess_paws/data/entitlements/entitlement_service.dart';
import 'package:chess_paws/data/progress/lesson_map.dart';
import 'package:chess_paws/data/progress/progress_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// An [AssetBundle] over in-memory strings.
class _Bundle extends CachingAssetBundle {
  _Bundle(this.files);

  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    final s = files[key];
    if (s == null) throw StateError('missing $key');
    return ByteData.sublistView(utf8.encode(s));
  }
}

Map<String, Object?> _lesson(String id, String chapter, String mode) => {
  'schemaVersion': 1,
  'id': id,
  'chapterId': chapter,
  'ageModes': [mode],
  'titleVoiceKey': 'uhu.t',
  'estimatedMinutes': 1,
  'intro': ['uhu.i'],
  'tasks': [
    for (var i = 0; i < 3; i++)
      {
        'id': 't$i',
        'type': 'tapSquares',
        'position': {'placement': '5/5/5/5/5'},
        'voice': {'instruction': 'uhu.x'},
        'mode': 'any',
        'targets': ['a1'],
        'solution': ['a1'],
      },
  ],
  'reward': {
    'stars': {'threeMaxHintPoints': 1, 'twoMaxHintPoints': 4},
  },
  'outro': 'uhu.o',
};

String _chapters({String unlock = 'previousLesson', String tier = 'free'}) =>
    jsonEncode({
      'schemaVersion': 1,
      'chapters': [
        {
          'id': 'one',
          'order': 1,
          'ageModes': ['toddler'],
          'titleVoiceKey': 'uhu.c1',
          'icon': 'chapter.one',
          'tier': 'free',
          'unlock': 'previousLesson',
          'lessons': {
            'toddler': ['one_t1', 'one_t2'],
          },
        },
        {
          'id': 'two',
          'order': 2,
          'ageModes': ['toddler'],
          'titleVoiceKey': 'uhu.c2',
          'icon': 'chapter.two',
          'tier': tier,
          'unlock': unlock,
          'lessons': {
            'toddler': ['two_t1', 'two_t2'],
          },
        },
      ],
    });

Map<String, String> _files({String? chapters, Map<String, String>? override}) =>
    {
      ContentRepository.chaptersKey: chapters ?? _chapters(),
      for (final (id, ch) in const [
        ('one_t1', 'one'),
        ('one_t2', 'one'),
        ('two_t1', 'two'),
        ('two_t2', 'two'),
      ])
        ContentRepository.lessonKey(id): jsonEncode(_lesson(id, ch, 'toddler')),
      ...?override,
    };

LessonProgress _done(String id, [int stars = 3]) => LessonProgress(
  lessonId: id,
  bestStars: stars,
  completedAt: DateTime(2026),
  attempts: 1,
);

void main() {
  group('parser rejects broken content with a clear message', () {
    String broken(void Function(Map<String, Object?> l) edit) {
      final l = _lesson('x_t1', 'x', 'toddler');
      edit(l);
      return jsonEncode(l);
    }

    final cases = <String, (void Function(Map<String, Object?>), String)>{
      'newer schema': ((l) => l['schemaVersion'] = 2, 'schemaVersion'),
      'bad JSON': ((l) {}, 'invalid JSON'),
      'missing intro': ((l) => l.remove('intro'), 'intro: is required'),
      'too few tasks': (
        (l) => (l['tasks']! as List).removeLast(),
        'needs 3–5 tasks',
      ),
      'off-board square': (
        (l) => ((l['tasks']! as List).first as Map)['targets'] = ['f6'],
        'tasks[0].targets[0]: f6 is off the 5x5 board',
      ),
      'unknown type': (
        (l) => ((l['tasks']! as List).first as Map)['type'] = 'dance',
        'tasks[0].type',
      ),
      'illegal FEN': (
        (l) => ((l['tasks']! as List).first as Map)['position'] = {
          'placement': 'P4/5/5/5/5',
        },
        'invalid position',
      ),
      'engine-only decoration': (
        (l) => ((l['tasks']! as List).first as Map)['decorations'] = [
          {
            'kind': 'pawprint',
            'squares': ['a1'],
          },
        ],
        'engine-only',
      ),
      'neutral overlaps targets': (
        (l) => ((l['tasks']! as List).first as Map)['neutral'] = ['a1'],
        'must not overlap',
      ),
      'no voice on an interactive task': (
        (l) => ((l['tasks']! as List).first as Map).remove('voice'),
        'voice: required',
      ),
      'toddler board too big': (
        (l) => ((l['tasks']! as List).first as Map)['position'] = {
          'placement': '6/6/6/6/6/6',
        },
        'at most 5×5',
      ),
      'whereCanGo with a piece that cannot move': (
        (l) => (l['tasks']! as List)[0] = {
          'id': 'stuck',
          'type': 'whereCanGo',
          // A Sun Bunny blocked by a Moon Bunny: no square to go to.
          'position': {'placement': '5/5/5/p4/P4'},
          'voice': {'instruction': 'uhu.common.praise.1'},
          'piece': 'a1',
          'solution': <String>[],
        },
        'no square to go to',
      ),
      'duplicate task ids': (
        (l) => ((l['tasks']! as List)[1] as Map)['id'] = 't0',
        'duplicate',
      ),
    };
    for (final MapEntry(key: name, value: (edit, message)) in cases.entries) {
      test(name, () {
        final json = name == 'bad JSON' ? '{nope' : broken(edit);
        expect(
          () => parseLesson(json, source: 'x_t1.json'),
          throwsA(
            isA<ContentException>()
                .having((e) => e.source, 'source', 'x_t1.json')
                .having((e) => e.message, 'message', contains(message)),
          ),
        );
      });
    }

    test('unknown fields are ignored (additive v1)', () {
      final json = broken((l) => l['futureField'] = {'a': 1});
      expect(parseLesson(json, source: 'x').id, 'x_t1');
    });

    test('rules override enables the pawn double step', () {
      final json = broken(
        (l) => (l['tasks']! as List)[0] = {
          'id': 'r',
          'type': 'reachSquare',
          'position': {
            'placement': '5/5/5/P4/5',
            'rules': {'pawnDoubleStep': true},
          },
          'piece': 'a2',
          'target': 'a4',
          'acceptPolicy': 'solution',
          'voice': {'instruction': 'uhu.x'},
          'solution': ['a2a4'],
        },
      );
      final task = parseLesson(json, source: 'x').tasks.first;
      expect(task.position.rules.allowPawnDoubleStep, isTrue);
    });
  });

  group('game lessons', () {
    Map<String, Object?> game() => {
      'schemaVersion': 1,
      'id': 'x_j9',
      'chapterId': 'x',
      'ageModes': ['junior'],
      'titleVoiceKey': 'uhu.t',
      'estimatedMinutes': 10,
      'type': 'game',
      'intro': ['uhu.i'],
      'game': {'opponent': 'hedgehog'},
      'outro': 'uhu.o',
    };

    test('parse with no tasks and the opponent', () {
      final l = parseLesson(jsonEncode(game()), source: 'x');
      expect(l.game?.opponent, 'hedgehog');
      expect(l.tasks, isEmpty);
      expect(l.stars.starsFor(0), 3);
      expect(l.voiceKeys, {'uhu.t', 'uhu.i', 'uhu.o'});
    });

    test('"type": "tasks" is an ordinary lesson', () {
      final l = _lesson('x_t1', 'x', 'toddler')..['type'] = 'tasks';
      expect(parseLesson(jsonEncode(l), source: 'x').game, isNull);
    });

    final cases = <String, (void Function(Map<String, Object?>), String)>{
      'unknown lesson type': ((l) => l['type'] = 'quiz', 'type: must be'),
      'unknown opponent': (
        (l) => l['game'] = {'opponent': 'dragon'},
        'game.opponent: unknown opponent',
      ),
      'no game': ((l) => l.remove('game'), 'game: is required'),
      'toddler': (
        (l) => l['ageModes'] = ['toddler'],
        'junior only',
      ),
      'tasks too': (
        (l) => l['tasks'] = <Object>[],
        'tasks: not allowed',
      ),
      'stars too': (
        (l) => l['reward'] = <String, Object>{},
        'reward: not allowed',
      ),
      'no outro': ((l) => l.remove('outro'), 'outro: is required'),
    };
    for (final MapEntry(key: name, value: (edit, message)) in cases.entries) {
      test('rejects: $name', () {
        final l = game();
        edit(l);
        expect(
          () => parseLesson(jsonEncode(l), source: 'x'),
          throwsA(
            isA<ContentException>().having(
              (e) => e.message,
              'message',
              contains(message),
            ),
          ),
        );
      });
    }
  });

  group('ContentRepository', () {
    test('loads chapters and lessons', () async {
      final catalog = await ContentRepository(_Bundle(_files())).load();
      expect(catalog.lessons.keys, hasLength(4));
      expect(catalog.problems, isEmpty);
      expect(catalog.lessonSequence(AgeMode.toddler), [
        'one_t1',
        'one_t2',
        'two_t1',
        'two_t2',
      ]);
    });

    test('a broken or mismatched lesson is reported, never thrown', () async {
      final warns = <String>[];
      final catalog = await ContentRepository(
        _Bundle(
          _files(
            override: {
              ContentRepository.lessonKey('one_t2'): '{"schemaVersion": 1}',
              ContentRepository.lessonKey('two_t1'): jsonEncode(
                _lesson('two_t1', 'one', 'toddler'),
              ),
            },
          )..remove(ContentRepository.lessonKey('two_t2')),
        ),
        warn: warns.add,
      ).load();
      expect(catalog.lessons.keys, ['one_t1']);
      expect(
        catalog.problems.keys,
        containsAll(['one_t2', 'two_t1', 'two_t2']),
      );
      expect(catalog.problems['two_t2'], contains('missing'));
      expect(catalog.problems['two_t1'], contains('chapter'));
      expect(warns, hasLength(3));
    });

    test('an unusable chapters.json is a ContentLoadException', () {
      expect(
        ContentRepository(_Bundle(_files(chapters: '[]'))).load(),
        throwsA(isA<ContentLoadException>()),
      );
    });

    test('loads the real bundled content', () async {
      final files = <String, String>{
        ContentRepository.chaptersKey: File(
          'assets/content/chapters.json',
        ).readAsStringSync(),
        for (final f in Directory(
          'assets/content/lessons',
        ).listSync().whereType<File>())
          'assets/content/lessons/${f.uri.pathSegments.last}': f
              .readAsStringSync(),
      };
      final catalog = await ContentRepository(_Bundle(files)).load();
      expect(catalog.problems, isEmpty);
      expect(catalog.lessons, hasLength(57));
    });
  });

  group('lesson map and unlock rules', () {
    late ContentCatalog catalog;
    setUp(() async {
      catalog = await ContentRepository(_Bundle(_files())).load();
    });

    List<LessonStatus> statuses(LessonMap m) =>
        m.lessons.map((l) => l.status).toList();

    test('fresh start: first lesson current, the rest sleeping', () {
      final m = buildLessonMap(
        catalog: catalog,
        mode: AgeMode.toddler,
        progress: const {},
      );
      expect(statuses(m), [
        LessonStatus.current,
        LessonStatus.sleeping,
        LessonStatus.sleeping,
        LessonStatus.sleeping,
      ]);
      expect(m.chapters.map((c) => c.status), [
        ChapterStatus.open,
        ChapterStatus.sleeping,
      ]);
      expect(m.currentLessonId, 'one_t1');
      expect(m.nextLessonInChapter('one_t1'), isNull, reason: 'sleeping');
    });

    test('completing a lesson unlocks the next, across chapters', () {
      final m = buildLessonMap(
        catalog: catalog,
        mode: AgeMode.toddler,
        progress: {'one_t1': _done('one_t1', 2), 'one_t2': _done('one_t2')},
      );
      expect(statuses(m), [
        LessonStatus.completed,
        LessonStatus.completed,
        LessonStatus.current,
        LessonStatus.sleeping,
      ]);
      expect(m.node('one_t1')!.stars, 2);
      expect(m.chapters.first.status, ChapterStatus.completed);
      expect(m.completesChapter('one_t2'), isTrue);
      expect(m.nextLessonInChapter('one_t2'), isNull, reason: 'other chapter');
      expect(m.nextLessonInChapter('one_t1'), 'one_t2');
    });

    test('unlock "always" opens the whole chapter', () async {
      final c = await ContentRepository(
        _Bundle(_files(chapters: _chapters(unlock: 'always'))),
      ).load();
      final m = buildLessonMap(
        catalog: c,
        mode: AgeMode.toddler,
        progress: const {},
      );
      expect(statuses(m).skip(2), [
        LessonStatus.available,
        LessonStatus.available,
      ]);
    });

    test(
      'premium only when the entitlement says no (kUnlockAll = true)',
      () async {
        final c = await ContentRepository(
          _Bundle(_files(chapters: _chapters(tier: 'premium'))),
        ).load();
        final progress = {'one_t1': _done('one_t1'), 'one_t2': _done('one_t2')};
        final open = buildLessonMap(
          catalog: c,
          mode: AgeMode.toddler,
          progress: progress,
        );
        expect(open.lessons.last.status, LessonStatus.sleeping);
        expect(open.chapters.last.status, isNot(ChapterStatus.premium));
        final locked = buildLessonMap(
          catalog: c,
          mode: AgeMode.toddler,
          progress: progress,
          entitlements: const EntitlementService(unlockAll: false),
        );
        expect(locked.chapters.last.status, ChapterStatus.premium);
        expect(statuses(locked).skip(2), everyElement(LessonStatus.premium));
        expect(locked.allCompleted, isFalse);
      },
    );

    test('a broken lesson never blocks the path', () async {
      final c = await ContentRepository(
        _Bundle(
          _files(
            override: {ContentRepository.lessonKey('one_t2'): '{}'},
          ),
        ),
        warn: (_) {},
      ).load();
      final m = buildLessonMap(
        catalog: c,
        mode: AgeMode.toddler,
        progress: {'one_t1': _done('one_t1')},
      );
      expect(statuses(m), [
        LessonStatus.completed,
        LessonStatus.unavailable,
        LessonStatus.current,
        LessonStatus.sleeping,
      ]);
      expect(LessonStatus.unavailable.isPlayable, isFalse);
    });

    test('all completed', () {
      final m = buildLessonMap(
        catalog: catalog,
        mode: AgeMode.toddler,
        progress: {
          for (final id in catalog.lessons.keys) id: _done(id),
        },
      );
      expect(m.allCompleted, isTrue);
      expect(m.currentLessonId, isNull);
    });

    test('other mode has no chapters here', () {
      final m = buildLessonMap(
        catalog: catalog,
        mode: AgeMode.junior,
        progress: const {},
      );
      expect(m.chapters, isEmpty);
    });
  });

  test('EntitlementService: free always, premium only when unlocked', () {
    const open = EntitlementService();
    expect(open.canAccess(ContentTier.premium), isTrue);
    const closed = EntitlementService(unlockAll: false);
    expect(closed.canAccess(ContentTier.free), isTrue);
    expect(closed.canAccess(ContentTier.premium), isFalse);
  });
}
