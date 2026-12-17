import 'package:chess_paws/core/settings/age_mode.dart';
import 'package:chess_paws/data/content/content_models.dart';
import 'package:chess_paws/data/content/content_parser.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:chess_paws/data/content/content_models.dart';
export 'package:chess_paws/data/content/content_parser.dart'
    show ContentException;

/// All lesson content, loaded and validated.
///
/// A lesson that fails to load or validate is not in [lessons]; its id
/// maps to a message in [problems] and the map shows it as unavailable
/// (never a crash, LESSON_SCHEMA §1).
@immutable
class ContentCatalog {
  const ContentCatalog({
    required this.chapters,
    required this.lessons,
    this.problems = const {},
  });

  final ChapterCatalog chapters;

  /// Valid lessons by id.
  final Map<String, Lesson> lessons;

  /// Lesson id → why it is unavailable.
  final Map<String, String> problems;

  /// The lesson, or `null` if it is unknown or broken.
  Lesson? lesson(String id) => lessons[id];

  /// Whether [id] can be played.
  bool isAvailable(String id) => lessons.containsKey(id);

  /// The mode's lesson sequence in map order (broken lessons included, so
  /// unlock order never shifts because of a bad file).
  List<String> lessonSequence(AgeMode mode) => chapters.lessonSequence(mode);
}

/// The whole content set could not be loaded (`chapters.json` missing or
/// invalid). The map shows its error state with a retry button.
final class ContentLoadException implements Exception {
  const ContentLoadException(this.message);

  final String message;

  @override
  String toString() => 'ContentLoadException: $message';
}

/// Loads content from an [AssetBundle] (`assets/content/...`).
class ContentRepository {
  ContentRepository(this._bundle, {void Function(String)? warn})
    : _warn = warn ?? debugPrint;

  final AssetBundle _bundle;
  final void Function(String message) _warn;

  static const chaptersKey = 'assets/content/chapters.json';

  /// Bundle path of a lesson file.
  static String lessonKey(String id) => 'assets/content/lessons/$id.json';

  /// Loads chapters and every lesson they reference. Throws
  /// [ContentLoadException] only if `chapters.json` itself is unusable.
  Future<ContentCatalog> load() async {
    final ChapterCatalog chapters;
    try {
      chapters = parseChapters(
        await _bundle.loadString(chaptersKey, cache: false),
      );
    } on ContentException catch (e) {
      throw ContentLoadException(e.toString());
    } on Object catch (e) {
      throw ContentLoadException('chapters.json could not be read: $e');
    }
    final lessons = <String, Lesson>{};
    final problems = <String, String>{};
    for (final chapter in chapters.chapters) {
      for (final mode in chapter.ageModes) {
        for (final id in chapter.lessonsFor(mode)) {
          if (lessons.containsKey(id) || problems.containsKey(id)) {
            final known = lessons[id];
            if (known != null && !known.ageModes.contains(mode)) {
              problems[id] =
                  '$id is listed for ${mode.name} but is not a '
                  '${mode.name} lesson';
              lessons.remove(id);
            }
            continue;
          }
          final problem = await _loadLesson(id, chapter, mode, lessons);
          if (problem != null) {
            problems[id] = problem;
            _warn('Content: lesson $id unavailable: $problem');
          }
        }
      }
    }
    return ContentCatalog(
      chapters: chapters,
      lessons: Map.unmodifiable(lessons),
      problems: Map.unmodifiable(problems),
    );
  }

  Future<String?> _loadLesson(
    String id,
    Chapter chapter,
    AgeMode mode,
    Map<String, Lesson> into,
  ) async {
    final String text;
    try {
      text = await _bundle.loadString(lessonKey(id), cache: false);
    } on Object {
      return 'file ${lessonKey(id)} is missing';
    }
    try {
      final lesson = parseLesson(text, source: '$id.json');
      if (lesson.id != id) return '$id.json has id "${lesson.id}"';
      if (lesson.chapterId != chapter.id) {
        return '$id.json belongs to chapter "${lesson.chapterId}", '
            'not "${chapter.id}"';
      }
      if (!lesson.ageModes.contains(mode)) {
        return '$id.json is not a ${mode.name} lesson';
      }
      into[id] = lesson;
      return null;
    } on ContentException catch (e) {
      return e.toString();
    }
  }
}

/// Content from the app bundle.
final contentRepositoryProvider = Provider<ContentRepository>(
  (ref) => ContentRepository(rootBundle),
);

/// All chapters and lessons. Fails only if `chapters.json` is unusable
/// (invalidate the provider to retry).
final contentCatalogProvider = FutureProvider<ContentCatalog>(
  (ref) => ref.watch(contentRepositoryProvider).load(),
);
