// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $LessonResultsTable extends LessonResults
    with TableInfo<$LessonResultsTable, LessonResultRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LessonResultsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _profileIdMeta = const VerificationMeta(
    'profileId',
  );
  @override
  late final GeneratedColumn<String> profileId = GeneratedColumn<String>(
    'profile_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lessonIdMeta = const VerificationMeta(
    'lessonId',
  );
  @override
  late final GeneratedColumn<String> lessonId = GeneratedColumn<String>(
    'lesson_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bestStarsMeta = const VerificationMeta(
    'bestStars',
  );
  @override
  late final GeneratedColumn<int> bestStars = GeneratedColumn<int>(
    'best_stars',
    aliasedName,
    false,
    check: () => ComparableExpr(bestStars).isBetweenValues(1, 3),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    profileId,
    lessonId,
    bestStars,
    completedAt,
    attempts,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lesson_results';
  @override
  VerificationContext validateIntegrity(
    Insertable<LessonResultRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('profile_id')) {
      context.handle(
        _profileIdMeta,
        profileId.isAcceptableOrUnknown(data['profile_id']!, _profileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_profileIdMeta);
    }
    if (data.containsKey('lesson_id')) {
      context.handle(
        _lessonIdMeta,
        lessonId.isAcceptableOrUnknown(data['lesson_id']!, _lessonIdMeta),
      );
    } else if (isInserting) {
      context.missing(_lessonIdMeta);
    }
    if (data.containsKey('best_stars')) {
      context.handle(
        _bestStarsMeta,
        bestStars.isAcceptableOrUnknown(data['best_stars']!, _bestStarsMeta),
      );
    } else if (isInserting) {
      context.missing(_bestStarsMeta);
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_completedAtMeta);
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {profileId, lessonId};
  @override
  LessonResultRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LessonResultRow(
      profileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}profile_id'],
      )!,
      lessonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lesson_id'],
      )!,
      bestStars: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}best_stars'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LessonResultsTable createAlias(String alias) {
    return $LessonResultsTable(attachedDatabase, alias);
  }
}

class LessonResultRow extends DataClass implements Insertable<LessonResultRow> {
  final String profileId;
  final String lessonId;

  /// Best stars ever earned, 1–3 (never 0, never decreases).
  final int bestStars;

  /// When the lesson was last completed.
  final DateTime completedAt;

  /// How many times the lesson was completed (half-done lessons are never
  /// saved, lesson.md §2).
  final int attempts;
  final DateTime updatedAt;
  const LessonResultRow({
    required this.profileId,
    required this.lessonId,
    required this.bestStars,
    required this.completedAt,
    required this.attempts,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['profile_id'] = Variable<String>(profileId);
    map['lesson_id'] = Variable<String>(lessonId);
    map['best_stars'] = Variable<int>(bestStars);
    map['completed_at'] = Variable<DateTime>(completedAt);
    map['attempts'] = Variable<int>(attempts);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LessonResultsCompanion toCompanion(bool nullToAbsent) {
    return LessonResultsCompanion(
      profileId: Value(profileId),
      lessonId: Value(lessonId),
      bestStars: Value(bestStars),
      completedAt: Value(completedAt),
      attempts: Value(attempts),
      updatedAt: Value(updatedAt),
    );
  }

  factory LessonResultRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LessonResultRow(
      profileId: serializer.fromJson<String>(json['profileId']),
      lessonId: serializer.fromJson<String>(json['lessonId']),
      bestStars: serializer.fromJson<int>(json['bestStars']),
      completedAt: serializer.fromJson<DateTime>(json['completedAt']),
      attempts: serializer.fromJson<int>(json['attempts']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'profileId': serializer.toJson<String>(profileId),
      'lessonId': serializer.toJson<String>(lessonId),
      'bestStars': serializer.toJson<int>(bestStars),
      'completedAt': serializer.toJson<DateTime>(completedAt),
      'attempts': serializer.toJson<int>(attempts),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LessonResultRow copyWith({
    String? profileId,
    String? lessonId,
    int? bestStars,
    DateTime? completedAt,
    int? attempts,
    DateTime? updatedAt,
  }) => LessonResultRow(
    profileId: profileId ?? this.profileId,
    lessonId: lessonId ?? this.lessonId,
    bestStars: bestStars ?? this.bestStars,
    completedAt: completedAt ?? this.completedAt,
    attempts: attempts ?? this.attempts,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LessonResultRow copyWithCompanion(LessonResultsCompanion data) {
    return LessonResultRow(
      profileId: data.profileId.present ? data.profileId.value : this.profileId,
      lessonId: data.lessonId.present ? data.lessonId.value : this.lessonId,
      bestStars: data.bestStars.present ? data.bestStars.value : this.bestStars,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LessonResultRow(')
          ..write('profileId: $profileId, ')
          ..write('lessonId: $lessonId, ')
          ..write('bestStars: $bestStars, ')
          ..write('completedAt: $completedAt, ')
          ..write('attempts: $attempts, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    profileId,
    lessonId,
    bestStars,
    completedAt,
    attempts,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LessonResultRow &&
          other.profileId == this.profileId &&
          other.lessonId == this.lessonId &&
          other.bestStars == this.bestStars &&
          other.completedAt == this.completedAt &&
          other.attempts == this.attempts &&
          other.updatedAt == this.updatedAt);
}

class LessonResultsCompanion extends UpdateCompanion<LessonResultRow> {
  final Value<String> profileId;
  final Value<String> lessonId;
  final Value<int> bestStars;
  final Value<DateTime> completedAt;
  final Value<int> attempts;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const LessonResultsCompanion({
    this.profileId = const Value.absent(),
    this.lessonId = const Value.absent(),
    this.bestStars = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.attempts = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LessonResultsCompanion.insert({
    required String profileId,
    required String lessonId,
    required int bestStars,
    required DateTime completedAt,
    this.attempts = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : profileId = Value(profileId),
       lessonId = Value(lessonId),
       bestStars = Value(bestStars),
       completedAt = Value(completedAt),
       updatedAt = Value(updatedAt);
  static Insertable<LessonResultRow> custom({
    Expression<String>? profileId,
    Expression<String>? lessonId,
    Expression<int>? bestStars,
    Expression<DateTime>? completedAt,
    Expression<int>? attempts,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (profileId != null) 'profile_id': profileId,
      if (lessonId != null) 'lesson_id': lessonId,
      if (bestStars != null) 'best_stars': bestStars,
      if (completedAt != null) 'completed_at': completedAt,
      if (attempts != null) 'attempts': attempts,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LessonResultsCompanion copyWith({
    Value<String>? profileId,
    Value<String>? lessonId,
    Value<int>? bestStars,
    Value<DateTime>? completedAt,
    Value<int>? attempts,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return LessonResultsCompanion(
      profileId: profileId ?? this.profileId,
      lessonId: lessonId ?? this.lessonId,
      bestStars: bestStars ?? this.bestStars,
      completedAt: completedAt ?? this.completedAt,
      attempts: attempts ?? this.attempts,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (profileId.present) {
      map['profile_id'] = Variable<String>(profileId.value);
    }
    if (lessonId.present) {
      map['lesson_id'] = Variable<String>(lessonId.value);
    }
    if (bestStars.present) {
      map['best_stars'] = Variable<int>(bestStars.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LessonResultsCompanion(')
          ..write('profileId: $profileId, ')
          ..write('lessonId: $lessonId, ')
          ..write('bestStars: $bestStars, ')
          ..write('completedAt: $completedAt, ')
          ..write('attempts: $attempts, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProfileSettingsTable extends ProfileSettings
    with TableInfo<$ProfileSettingsTable, ProfileSettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfileSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _profileIdMeta = const VerificationMeta(
    'profileId',
  );
  @override
  late final GeneratedColumn<String> profileId = GeneratedColumn<String>(
    'profile_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<AgeMode, String> ageMode =
      GeneratedColumn<String>(
        'age_mode',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(AgeMode.junior.name),
      ).withConverter<AgeMode>($ProfileSettingsTable.$converterageMode);
  static const VerificationMeta _subtitlesMeta = const VerificationMeta(
    'subtitles',
  );
  @override
  late final GeneratedColumn<bool> subtitles = GeneratedColumn<bool>(
    'subtitles',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("subtitles" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _mapGreetedMeta = const VerificationMeta(
    'mapGreeted',
  );
  @override
  late final GeneratedColumn<bool> mapGreeted = GeneratedColumn<bool>(
    'map_greeted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("map_greeted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _languageCodeMeta = const VerificationMeta(
    'languageCode',
  );
  @override
  late final GeneratedColumn<String> languageCode = GeneratedColumn<String>(
    'language_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ForestAnimal?, String> animal =
      GeneratedColumn<String>(
        'animal',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<ForestAnimal?>($ProfileSettingsTable.$converteranimaln);
  static const VerificationMeta _onboardedMeta = const VerificationMeta(
    'onboarded',
  );
  @override
  late final GeneratedColumn<bool> onboarded = GeneratedColumn<bool>(
    'onboarded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("onboarded" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _costumeMeta = const VerificationMeta(
    'costume',
  );
  @override
  late final GeneratedColumn<String> costume = GeneratedColumn<String>(
    'costume',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _boardThemeMeta = const VerificationMeta(
    'boardTheme',
  );
  @override
  late final GeneratedColumn<String> boardTheme = GeneratedColumn<String>(
    'board_theme',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _classicPiecesMeta = const VerificationMeta(
    'classicPieces',
  );
  @override
  late final GeneratedColumn<bool> classicPieces = GeneratedColumn<bool>(
    'classic_pieces',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("classic_pieces" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _coordinatesMeta = const VerificationMeta(
    'coordinates',
  );
  @override
  late final GeneratedColumn<bool> coordinates = GeneratedColumn<bool>(
    'coordinates',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("coordinates" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _nicknameMeta = const VerificationMeta(
    'nickname',
  );
  @override
  late final GeneratedColumn<String> nickname = GeneratedColumn<String>(
    'nickname',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _soundsMeta = const VerificationMeta('sounds');
  @override
  late final GeneratedColumn<bool> sounds = GeneratedColumn<bool>(
    'sounds',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("sounds" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _voiceMeta = const VerificationMeta('voice');
  @override
  late final GeneratedColumn<bool> voice = GeneratedColumn<bool>(
    'voice',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("voice" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _dailyLimitMinutesMeta = const VerificationMeta(
    'dailyLimitMinutes',
  );
  @override
  late final GeneratedColumn<int> dailyLimitMinutes = GeneratedColumn<int>(
    'daily_limit_minutes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    profileId,
    ageMode,
    subtitles,
    mapGreeted,
    languageCode,
    animal,
    onboarded,
    costume,
    boardTheme,
    classicPieces,
    coordinates,
    nickname,
    sounds,
    voice,
    dailyLimitMinutes,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'profile_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProfileSettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('profile_id')) {
      context.handle(
        _profileIdMeta,
        profileId.isAcceptableOrUnknown(data['profile_id']!, _profileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_profileIdMeta);
    }
    if (data.containsKey('subtitles')) {
      context.handle(
        _subtitlesMeta,
        subtitles.isAcceptableOrUnknown(data['subtitles']!, _subtitlesMeta),
      );
    }
    if (data.containsKey('map_greeted')) {
      context.handle(
        _mapGreetedMeta,
        mapGreeted.isAcceptableOrUnknown(data['map_greeted']!, _mapGreetedMeta),
      );
    }
    if (data.containsKey('language_code')) {
      context.handle(
        _languageCodeMeta,
        languageCode.isAcceptableOrUnknown(
          data['language_code']!,
          _languageCodeMeta,
        ),
      );
    }
    if (data.containsKey('onboarded')) {
      context.handle(
        _onboardedMeta,
        onboarded.isAcceptableOrUnknown(data['onboarded']!, _onboardedMeta),
      );
    }
    if (data.containsKey('costume')) {
      context.handle(
        _costumeMeta,
        costume.isAcceptableOrUnknown(data['costume']!, _costumeMeta),
      );
    }
    if (data.containsKey('board_theme')) {
      context.handle(
        _boardThemeMeta,
        boardTheme.isAcceptableOrUnknown(data['board_theme']!, _boardThemeMeta),
      );
    }
    if (data.containsKey('classic_pieces')) {
      context.handle(
        _classicPiecesMeta,
        classicPieces.isAcceptableOrUnknown(
          data['classic_pieces']!,
          _classicPiecesMeta,
        ),
      );
    }
    if (data.containsKey('coordinates')) {
      context.handle(
        _coordinatesMeta,
        coordinates.isAcceptableOrUnknown(
          data['coordinates']!,
          _coordinatesMeta,
        ),
      );
    }
    if (data.containsKey('nickname')) {
      context.handle(
        _nicknameMeta,
        nickname.isAcceptableOrUnknown(data['nickname']!, _nicknameMeta),
      );
    }
    if (data.containsKey('sounds')) {
      context.handle(
        _soundsMeta,
        sounds.isAcceptableOrUnknown(data['sounds']!, _soundsMeta),
      );
    }
    if (data.containsKey('voice')) {
      context.handle(
        _voiceMeta,
        voice.isAcceptableOrUnknown(data['voice']!, _voiceMeta),
      );
    }
    if (data.containsKey('daily_limit_minutes')) {
      context.handle(
        _dailyLimitMinutesMeta,
        dailyLimitMinutes.isAcceptableOrUnknown(
          data['daily_limit_minutes']!,
          _dailyLimitMinutesMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {profileId};
  @override
  ProfileSettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProfileSettingsRow(
      profileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}profile_id'],
      )!,
      ageMode: $ProfileSettingsTable.$converterageMode.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}age_mode'],
        )!,
      ),
      subtitles: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}subtitles'],
      )!,
      mapGreeted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}map_greeted'],
      )!,
      languageCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language_code'],
      ),
      animal: $ProfileSettingsTable.$converteranimaln.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}animal'],
        ),
      ),
      onboarded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}onboarded'],
      )!,
      costume: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}costume'],
      ),
      boardTheme: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}board_theme'],
      ),
      classicPieces: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}classic_pieces'],
      )!,
      coordinates: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}coordinates'],
      )!,
      nickname: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nickname'],
      ),
      sounds: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}sounds'],
      )!,
      voice: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}voice'],
      )!,
      dailyLimitMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}daily_limit_minutes'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ProfileSettingsTable createAlias(String alias) {
    return $ProfileSettingsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<AgeMode, String, String> $converterageMode =
      const EnumNameConverter<AgeMode>(AgeMode.values);
  static JsonTypeConverter2<ForestAnimal, String, String> $converteranimal =
      const EnumNameConverter<ForestAnimal>(ForestAnimal.values);
  static JsonTypeConverter2<ForestAnimal?, String?, String?> $converteranimaln =
      JsonTypeConverter2.asNullable($converteranimal);
}

class ProfileSettingsRow extends DataClass
    implements Insertable<ProfileSettingsRow> {
  final String profileId;

  /// Default 6–10 (D-017).
  final AgeMode ageMode;

  /// Junior subtitles under Uhu (default on, lesson.md §3.2).
  final bool subtitles;

  /// The first map greeting was played (map.md §6, `mapGreeted`).
  final bool mapGreeted;

  /// App language (`az`, `ru`, `en`); null = follow the device (since v2).
  final String? languageCode;

  /// The animal the child picked (since v2).
  final ForestAnimal? animal;

  /// The first-launch screens were finished (since v2).
  final bool onboarded;

  /// Id of the worn costume; null = none (since v3).
  final String? costume;

  /// Id of the board theme; null = the default one (since v3).
  final String? boardTheme;

  /// Games show real chess pieces instead of the animals (since v5, D-036).
  final bool classicPieces;

  /// Letters and numbers on the board edge, 6–10 (since v6, D-037).
  final bool coordinates;

  /// The child's nickname; null = none (since v4, D-027). Shown only: never
  /// logged, never spoken.
  final String? nickname;

  /// Sound effects and haptics (since v4).
  final bool sounds;

  /// Uhu's voice; ignored in the 3-5 mode (since v4).
  final bool voice;

  /// Daily screen-time limit; null = off (since v4).
  final int? dailyLimitMinutes;
  final DateTime updatedAt;
  const ProfileSettingsRow({
    required this.profileId,
    required this.ageMode,
    required this.subtitles,
    required this.mapGreeted,
    this.languageCode,
    this.animal,
    required this.onboarded,
    this.costume,
    this.boardTheme,
    required this.classicPieces,
    required this.coordinates,
    this.nickname,
    required this.sounds,
    required this.voice,
    this.dailyLimitMinutes,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['profile_id'] = Variable<String>(profileId);
    {
      map['age_mode'] = Variable<String>(
        $ProfileSettingsTable.$converterageMode.toSql(ageMode),
      );
    }
    map['subtitles'] = Variable<bool>(subtitles);
    map['map_greeted'] = Variable<bool>(mapGreeted);
    if (!nullToAbsent || languageCode != null) {
      map['language_code'] = Variable<String>(languageCode);
    }
    if (!nullToAbsent || animal != null) {
      map['animal'] = Variable<String>(
        $ProfileSettingsTable.$converteranimaln.toSql(animal),
      );
    }
    map['onboarded'] = Variable<bool>(onboarded);
    if (!nullToAbsent || costume != null) {
      map['costume'] = Variable<String>(costume);
    }
    if (!nullToAbsent || boardTheme != null) {
      map['board_theme'] = Variable<String>(boardTheme);
    }
    map['classic_pieces'] = Variable<bool>(classicPieces);
    map['coordinates'] = Variable<bool>(coordinates);
    if (!nullToAbsent || nickname != null) {
      map['nickname'] = Variable<String>(nickname);
    }
    map['sounds'] = Variable<bool>(sounds);
    map['voice'] = Variable<bool>(voice);
    if (!nullToAbsent || dailyLimitMinutes != null) {
      map['daily_limit_minutes'] = Variable<int>(dailyLimitMinutes);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ProfileSettingsCompanion toCompanion(bool nullToAbsent) {
    return ProfileSettingsCompanion(
      profileId: Value(profileId),
      ageMode: Value(ageMode),
      subtitles: Value(subtitles),
      mapGreeted: Value(mapGreeted),
      languageCode: languageCode == null && nullToAbsent
          ? const Value.absent()
          : Value(languageCode),
      animal: animal == null && nullToAbsent
          ? const Value.absent()
          : Value(animal),
      onboarded: Value(onboarded),
      costume: costume == null && nullToAbsent
          ? const Value.absent()
          : Value(costume),
      boardTheme: boardTheme == null && nullToAbsent
          ? const Value.absent()
          : Value(boardTheme),
      classicPieces: Value(classicPieces),
      coordinates: Value(coordinates),
      nickname: nickname == null && nullToAbsent
          ? const Value.absent()
          : Value(nickname),
      sounds: Value(sounds),
      voice: Value(voice),
      dailyLimitMinutes: dailyLimitMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(dailyLimitMinutes),
      updatedAt: Value(updatedAt),
    );
  }

  factory ProfileSettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProfileSettingsRow(
      profileId: serializer.fromJson<String>(json['profileId']),
      ageMode: $ProfileSettingsTable.$converterageMode.fromJson(
        serializer.fromJson<String>(json['ageMode']),
      ),
      subtitles: serializer.fromJson<bool>(json['subtitles']),
      mapGreeted: serializer.fromJson<bool>(json['mapGreeted']),
      languageCode: serializer.fromJson<String?>(json['languageCode']),
      animal: $ProfileSettingsTable.$converteranimaln.fromJson(
        serializer.fromJson<String?>(json['animal']),
      ),
      onboarded: serializer.fromJson<bool>(json['onboarded']),
      costume: serializer.fromJson<String?>(json['costume']),
      boardTheme: serializer.fromJson<String?>(json['boardTheme']),
      classicPieces: serializer.fromJson<bool>(json['classicPieces']),
      coordinates: serializer.fromJson<bool>(json['coordinates']),
      nickname: serializer.fromJson<String?>(json['nickname']),
      sounds: serializer.fromJson<bool>(json['sounds']),
      voice: serializer.fromJson<bool>(json['voice']),
      dailyLimitMinutes: serializer.fromJson<int?>(json['dailyLimitMinutes']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'profileId': serializer.toJson<String>(profileId),
      'ageMode': serializer.toJson<String>(
        $ProfileSettingsTable.$converterageMode.toJson(ageMode),
      ),
      'subtitles': serializer.toJson<bool>(subtitles),
      'mapGreeted': serializer.toJson<bool>(mapGreeted),
      'languageCode': serializer.toJson<String?>(languageCode),
      'animal': serializer.toJson<String?>(
        $ProfileSettingsTable.$converteranimaln.toJson(animal),
      ),
      'onboarded': serializer.toJson<bool>(onboarded),
      'costume': serializer.toJson<String?>(costume),
      'boardTheme': serializer.toJson<String?>(boardTheme),
      'classicPieces': serializer.toJson<bool>(classicPieces),
      'coordinates': serializer.toJson<bool>(coordinates),
      'nickname': serializer.toJson<String?>(nickname),
      'sounds': serializer.toJson<bool>(sounds),
      'voice': serializer.toJson<bool>(voice),
      'dailyLimitMinutes': serializer.toJson<int?>(dailyLimitMinutes),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ProfileSettingsRow copyWith({
    String? profileId,
    AgeMode? ageMode,
    bool? subtitles,
    bool? mapGreeted,
    Value<String?> languageCode = const Value.absent(),
    Value<ForestAnimal?> animal = const Value.absent(),
    bool? onboarded,
    Value<String?> costume = const Value.absent(),
    Value<String?> boardTheme = const Value.absent(),
    bool? classicPieces,
    bool? coordinates,
    Value<String?> nickname = const Value.absent(),
    bool? sounds,
    bool? voice,
    Value<int?> dailyLimitMinutes = const Value.absent(),
    DateTime? updatedAt,
  }) => ProfileSettingsRow(
    profileId: profileId ?? this.profileId,
    ageMode: ageMode ?? this.ageMode,
    subtitles: subtitles ?? this.subtitles,
    mapGreeted: mapGreeted ?? this.mapGreeted,
    languageCode: languageCode.present ? languageCode.value : this.languageCode,
    animal: animal.present ? animal.value : this.animal,
    onboarded: onboarded ?? this.onboarded,
    costume: costume.present ? costume.value : this.costume,
    boardTheme: boardTheme.present ? boardTheme.value : this.boardTheme,
    classicPieces: classicPieces ?? this.classicPieces,
    coordinates: coordinates ?? this.coordinates,
    nickname: nickname.present ? nickname.value : this.nickname,
    sounds: sounds ?? this.sounds,
    voice: voice ?? this.voice,
    dailyLimitMinutes: dailyLimitMinutes.present
        ? dailyLimitMinutes.value
        : this.dailyLimitMinutes,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ProfileSettingsRow copyWithCompanion(ProfileSettingsCompanion data) {
    return ProfileSettingsRow(
      profileId: data.profileId.present ? data.profileId.value : this.profileId,
      ageMode: data.ageMode.present ? data.ageMode.value : this.ageMode,
      subtitles: data.subtitles.present ? data.subtitles.value : this.subtitles,
      mapGreeted: data.mapGreeted.present
          ? data.mapGreeted.value
          : this.mapGreeted,
      languageCode: data.languageCode.present
          ? data.languageCode.value
          : this.languageCode,
      animal: data.animal.present ? data.animal.value : this.animal,
      onboarded: data.onboarded.present ? data.onboarded.value : this.onboarded,
      costume: data.costume.present ? data.costume.value : this.costume,
      boardTheme: data.boardTheme.present
          ? data.boardTheme.value
          : this.boardTheme,
      classicPieces: data.classicPieces.present
          ? data.classicPieces.value
          : this.classicPieces,
      coordinates: data.coordinates.present
          ? data.coordinates.value
          : this.coordinates,
      nickname: data.nickname.present ? data.nickname.value : this.nickname,
      sounds: data.sounds.present ? data.sounds.value : this.sounds,
      voice: data.voice.present ? data.voice.value : this.voice,
      dailyLimitMinutes: data.dailyLimitMinutes.present
          ? data.dailyLimitMinutes.value
          : this.dailyLimitMinutes,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProfileSettingsRow(')
          ..write('profileId: $profileId, ')
          ..write('ageMode: $ageMode, ')
          ..write('subtitles: $subtitles, ')
          ..write('mapGreeted: $mapGreeted, ')
          ..write('languageCode: $languageCode, ')
          ..write('animal: $animal, ')
          ..write('onboarded: $onboarded, ')
          ..write('costume: $costume, ')
          ..write('boardTheme: $boardTheme, ')
          ..write('classicPieces: $classicPieces, ')
          ..write('coordinates: $coordinates, ')
          ..write('nickname: $nickname, ')
          ..write('sounds: $sounds, ')
          ..write('voice: $voice, ')
          ..write('dailyLimitMinutes: $dailyLimitMinutes, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    profileId,
    ageMode,
    subtitles,
    mapGreeted,
    languageCode,
    animal,
    onboarded,
    costume,
    boardTheme,
    classicPieces,
    coordinates,
    nickname,
    sounds,
    voice,
    dailyLimitMinutes,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProfileSettingsRow &&
          other.profileId == this.profileId &&
          other.ageMode == this.ageMode &&
          other.subtitles == this.subtitles &&
          other.mapGreeted == this.mapGreeted &&
          other.languageCode == this.languageCode &&
          other.animal == this.animal &&
          other.onboarded == this.onboarded &&
          other.costume == this.costume &&
          other.boardTheme == this.boardTheme &&
          other.classicPieces == this.classicPieces &&
          other.coordinates == this.coordinates &&
          other.nickname == this.nickname &&
          other.sounds == this.sounds &&
          other.voice == this.voice &&
          other.dailyLimitMinutes == this.dailyLimitMinutes &&
          other.updatedAt == this.updatedAt);
}

class ProfileSettingsCompanion extends UpdateCompanion<ProfileSettingsRow> {
  final Value<String> profileId;
  final Value<AgeMode> ageMode;
  final Value<bool> subtitles;
  final Value<bool> mapGreeted;
  final Value<String?> languageCode;
  final Value<ForestAnimal?> animal;
  final Value<bool> onboarded;
  final Value<String?> costume;
  final Value<String?> boardTheme;
  final Value<bool> classicPieces;
  final Value<bool> coordinates;
  final Value<String?> nickname;
  final Value<bool> sounds;
  final Value<bool> voice;
  final Value<int?> dailyLimitMinutes;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ProfileSettingsCompanion({
    this.profileId = const Value.absent(),
    this.ageMode = const Value.absent(),
    this.subtitles = const Value.absent(),
    this.mapGreeted = const Value.absent(),
    this.languageCode = const Value.absent(),
    this.animal = const Value.absent(),
    this.onboarded = const Value.absent(),
    this.costume = const Value.absent(),
    this.boardTheme = const Value.absent(),
    this.classicPieces = const Value.absent(),
    this.coordinates = const Value.absent(),
    this.nickname = const Value.absent(),
    this.sounds = const Value.absent(),
    this.voice = const Value.absent(),
    this.dailyLimitMinutes = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProfileSettingsCompanion.insert({
    required String profileId,
    this.ageMode = const Value.absent(),
    this.subtitles = const Value.absent(),
    this.mapGreeted = const Value.absent(),
    this.languageCode = const Value.absent(),
    this.animal = const Value.absent(),
    this.onboarded = const Value.absent(),
    this.costume = const Value.absent(),
    this.boardTheme = const Value.absent(),
    this.classicPieces = const Value.absent(),
    this.coordinates = const Value.absent(),
    this.nickname = const Value.absent(),
    this.sounds = const Value.absent(),
    this.voice = const Value.absent(),
    this.dailyLimitMinutes = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : profileId = Value(profileId),
       updatedAt = Value(updatedAt);
  static Insertable<ProfileSettingsRow> custom({
    Expression<String>? profileId,
    Expression<String>? ageMode,
    Expression<bool>? subtitles,
    Expression<bool>? mapGreeted,
    Expression<String>? languageCode,
    Expression<String>? animal,
    Expression<bool>? onboarded,
    Expression<String>? costume,
    Expression<String>? boardTheme,
    Expression<bool>? classicPieces,
    Expression<bool>? coordinates,
    Expression<String>? nickname,
    Expression<bool>? sounds,
    Expression<bool>? voice,
    Expression<int>? dailyLimitMinutes,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (profileId != null) 'profile_id': profileId,
      if (ageMode != null) 'age_mode': ageMode,
      if (subtitles != null) 'subtitles': subtitles,
      if (mapGreeted != null) 'map_greeted': mapGreeted,
      if (languageCode != null) 'language_code': languageCode,
      if (animal != null) 'animal': animal,
      if (onboarded != null) 'onboarded': onboarded,
      if (costume != null) 'costume': costume,
      if (boardTheme != null) 'board_theme': boardTheme,
      if (classicPieces != null) 'classic_pieces': classicPieces,
      if (coordinates != null) 'coordinates': coordinates,
      if (nickname != null) 'nickname': nickname,
      if (sounds != null) 'sounds': sounds,
      if (voice != null) 'voice': voice,
      if (dailyLimitMinutes != null) 'daily_limit_minutes': dailyLimitMinutes,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProfileSettingsCompanion copyWith({
    Value<String>? profileId,
    Value<AgeMode>? ageMode,
    Value<bool>? subtitles,
    Value<bool>? mapGreeted,
    Value<String?>? languageCode,
    Value<ForestAnimal?>? animal,
    Value<bool>? onboarded,
    Value<String?>? costume,
    Value<String?>? boardTheme,
    Value<bool>? classicPieces,
    Value<bool>? coordinates,
    Value<String?>? nickname,
    Value<bool>? sounds,
    Value<bool>? voice,
    Value<int?>? dailyLimitMinutes,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ProfileSettingsCompanion(
      profileId: profileId ?? this.profileId,
      ageMode: ageMode ?? this.ageMode,
      subtitles: subtitles ?? this.subtitles,
      mapGreeted: mapGreeted ?? this.mapGreeted,
      languageCode: languageCode ?? this.languageCode,
      animal: animal ?? this.animal,
      onboarded: onboarded ?? this.onboarded,
      costume: costume ?? this.costume,
      boardTheme: boardTheme ?? this.boardTheme,
      classicPieces: classicPieces ?? this.classicPieces,
      coordinates: coordinates ?? this.coordinates,
      nickname: nickname ?? this.nickname,
      sounds: sounds ?? this.sounds,
      voice: voice ?? this.voice,
      dailyLimitMinutes: dailyLimitMinutes ?? this.dailyLimitMinutes,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (profileId.present) {
      map['profile_id'] = Variable<String>(profileId.value);
    }
    if (ageMode.present) {
      map['age_mode'] = Variable<String>(
        $ProfileSettingsTable.$converterageMode.toSql(ageMode.value),
      );
    }
    if (subtitles.present) {
      map['subtitles'] = Variable<bool>(subtitles.value);
    }
    if (mapGreeted.present) {
      map['map_greeted'] = Variable<bool>(mapGreeted.value);
    }
    if (languageCode.present) {
      map['language_code'] = Variable<String>(languageCode.value);
    }
    if (animal.present) {
      map['animal'] = Variable<String>(
        $ProfileSettingsTable.$converteranimaln.toSql(animal.value),
      );
    }
    if (onboarded.present) {
      map['onboarded'] = Variable<bool>(onboarded.value);
    }
    if (costume.present) {
      map['costume'] = Variable<String>(costume.value);
    }
    if (boardTheme.present) {
      map['board_theme'] = Variable<String>(boardTheme.value);
    }
    if (classicPieces.present) {
      map['classic_pieces'] = Variable<bool>(classicPieces.value);
    }
    if (coordinates.present) {
      map['coordinates'] = Variable<bool>(coordinates.value);
    }
    if (nickname.present) {
      map['nickname'] = Variable<String>(nickname.value);
    }
    if (sounds.present) {
      map['sounds'] = Variable<bool>(sounds.value);
    }
    if (voice.present) {
      map['voice'] = Variable<bool>(voice.value);
    }
    if (dailyLimitMinutes.present) {
      map['daily_limit_minutes'] = Variable<int>(dailyLimitMinutes.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProfileSettingsCompanion(')
          ..write('profileId: $profileId, ')
          ..write('ageMode: $ageMode, ')
          ..write('subtitles: $subtitles, ')
          ..write('mapGreeted: $mapGreeted, ')
          ..write('languageCode: $languageCode, ')
          ..write('animal: $animal, ')
          ..write('onboarded: $onboarded, ')
          ..write('costume: $costume, ')
          ..write('boardTheme: $boardTheme, ')
          ..write('classicPieces: $classicPieces, ')
          ..write('coordinates: $coordinates, ')
          ..write('nickname: $nickname, ')
          ..write('sounds: $sounds, ')
          ..write('voice: $voice, ')
          ..write('dailyLimitMinutes: $dailyLimitMinutes, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DailyQuestsTable extends DailyQuests
    with TableInfo<$DailyQuestsTable, DailyQuestRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailyQuestsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _profileIdMeta = const VerificationMeta(
    'profileId',
  );
  @override
  late final GeneratedColumn<String> profileId = GeneratedColumn<String>(
    'profile_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _levelIdMeta = const VerificationMeta(
    'levelId',
  );
  @override
  late final GeneratedColumn<String> levelId = GeneratedColumn<String>(
    'level_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    profileId,
    day,
    levelId,
    completedAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_quests';
  @override
  VerificationContext validateIntegrity(
    Insertable<DailyQuestRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('profile_id')) {
      context.handle(
        _profileIdMeta,
        profileId.isAcceptableOrUnknown(data['profile_id']!, _profileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_profileIdMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('level_id')) {
      context.handle(
        _levelIdMeta,
        levelId.isAcceptableOrUnknown(data['level_id']!, _levelIdMeta),
      );
    } else if (isInserting) {
      context.missing(_levelIdMeta);
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {profileId, day};
  @override
  DailyQuestRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DailyQuestRow(
      profileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}profile_id'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
      levelId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}level_id'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $DailyQuestsTable createAlias(String alias) {
    return $DailyQuestsTable(attachedDatabase, alias);
  }
}

class DailyQuestRow extends DataClass implements Insertable<DailyQuestRow> {
  final String profileId;

  /// Local calendar day, `YYYY-MM-DD`.
  final String day;
  final String levelId;

  /// First completion on that day; null = not completed.
  final DateTime? completedAt;
  final DateTime updatedAt;
  const DailyQuestRow({
    required this.profileId,
    required this.day,
    required this.levelId,
    this.completedAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['profile_id'] = Variable<String>(profileId);
    map['day'] = Variable<String>(day);
    map['level_id'] = Variable<String>(levelId);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  DailyQuestsCompanion toCompanion(bool nullToAbsent) {
    return DailyQuestsCompanion(
      profileId: Value(profileId),
      day: Value(day),
      levelId: Value(levelId),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory DailyQuestRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DailyQuestRow(
      profileId: serializer.fromJson<String>(json['profileId']),
      day: serializer.fromJson<String>(json['day']),
      levelId: serializer.fromJson<String>(json['levelId']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'profileId': serializer.toJson<String>(profileId),
      'day': serializer.toJson<String>(day),
      'levelId': serializer.toJson<String>(levelId),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  DailyQuestRow copyWith({
    String? profileId,
    String? day,
    String? levelId,
    Value<DateTime?> completedAt = const Value.absent(),
    DateTime? updatedAt,
  }) => DailyQuestRow(
    profileId: profileId ?? this.profileId,
    day: day ?? this.day,
    levelId: levelId ?? this.levelId,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  DailyQuestRow copyWithCompanion(DailyQuestsCompanion data) {
    return DailyQuestRow(
      profileId: data.profileId.present ? data.profileId.value : this.profileId,
      day: data.day.present ? data.day.value : this.day,
      levelId: data.levelId.present ? data.levelId.value : this.levelId,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DailyQuestRow(')
          ..write('profileId: $profileId, ')
          ..write('day: $day, ')
          ..write('levelId: $levelId, ')
          ..write('completedAt: $completedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(profileId, day, levelId, completedAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DailyQuestRow &&
          other.profileId == this.profileId &&
          other.day == this.day &&
          other.levelId == this.levelId &&
          other.completedAt == this.completedAt &&
          other.updatedAt == this.updatedAt);
}

class DailyQuestsCompanion extends UpdateCompanion<DailyQuestRow> {
  final Value<String> profileId;
  final Value<String> day;
  final Value<String> levelId;
  final Value<DateTime?> completedAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const DailyQuestsCompanion({
    this.profileId = const Value.absent(),
    this.day = const Value.absent(),
    this.levelId = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DailyQuestsCompanion.insert({
    required String profileId,
    required String day,
    required String levelId,
    this.completedAt = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : profileId = Value(profileId),
       day = Value(day),
       levelId = Value(levelId),
       updatedAt = Value(updatedAt);
  static Insertable<DailyQuestRow> custom({
    Expression<String>? profileId,
    Expression<String>? day,
    Expression<String>? levelId,
    Expression<DateTime>? completedAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (profileId != null) 'profile_id': profileId,
      if (day != null) 'day': day,
      if (levelId != null) 'level_id': levelId,
      if (completedAt != null) 'completed_at': completedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DailyQuestsCompanion copyWith({
    Value<String>? profileId,
    Value<String>? day,
    Value<String>? levelId,
    Value<DateTime?>? completedAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return DailyQuestsCompanion(
      profileId: profileId ?? this.profileId,
      day: day ?? this.day,
      levelId: levelId ?? this.levelId,
      completedAt: completedAt ?? this.completedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (profileId.present) {
      map['profile_id'] = Variable<String>(profileId.value);
    }
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (levelId.present) {
      map['level_id'] = Variable<String>(levelId.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DailyQuestsCompanion(')
          ..write('profileId: $profileId, ')
          ..write('day: $day, ')
          ..write('levelId: $levelId, ')
          ..write('completedAt: $completedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SeenRewardsTable extends SeenRewards
    with TableInfo<$SeenRewardsTable, SeenRewardRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SeenRewardsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _profileIdMeta = const VerificationMeta(
    'profileId',
  );
  @override
  late final GeneratedColumn<String> profileId = GeneratedColumn<String>(
    'profile_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rewardIdMeta = const VerificationMeta(
    'rewardId',
  );
  @override
  late final GeneratedColumn<String> rewardId = GeneratedColumn<String>(
    'reward_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [profileId, rewardId, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'seen_rewards';
  @override
  VerificationContext validateIntegrity(
    Insertable<SeenRewardRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('profile_id')) {
      context.handle(
        _profileIdMeta,
        profileId.isAcceptableOrUnknown(data['profile_id']!, _profileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_profileIdMeta);
    }
    if (data.containsKey('reward_id')) {
      context.handle(
        _rewardIdMeta,
        rewardId.isAcceptableOrUnknown(data['reward_id']!, _rewardIdMeta),
      );
    } else if (isInserting) {
      context.missing(_rewardIdMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {profileId, rewardId};
  @override
  SeenRewardRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SeenRewardRow(
      profileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}profile_id'],
      )!,
      rewardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reward_id'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SeenRewardsTable createAlias(String alias) {
    return $SeenRewardsTable(attachedDatabase, alias);
  }
}

class SeenRewardRow extends DataClass implements Insertable<SeenRewardRow> {
  final String profileId;

  /// `Reward.key`, e.g. `sticker:beaver`.
  final String rewardId;
  final DateTime updatedAt;
  const SeenRewardRow({
    required this.profileId,
    required this.rewardId,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['profile_id'] = Variable<String>(profileId);
    map['reward_id'] = Variable<String>(rewardId);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  SeenRewardsCompanion toCompanion(bool nullToAbsent) {
    return SeenRewardsCompanion(
      profileId: Value(profileId),
      rewardId: Value(rewardId),
      updatedAt: Value(updatedAt),
    );
  }

  factory SeenRewardRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SeenRewardRow(
      profileId: serializer.fromJson<String>(json['profileId']),
      rewardId: serializer.fromJson<String>(json['rewardId']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'profileId': serializer.toJson<String>(profileId),
      'rewardId': serializer.toJson<String>(rewardId),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  SeenRewardRow copyWith({
    String? profileId,
    String? rewardId,
    DateTime? updatedAt,
  }) => SeenRewardRow(
    profileId: profileId ?? this.profileId,
    rewardId: rewardId ?? this.rewardId,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SeenRewardRow copyWithCompanion(SeenRewardsCompanion data) {
    return SeenRewardRow(
      profileId: data.profileId.present ? data.profileId.value : this.profileId,
      rewardId: data.rewardId.present ? data.rewardId.value : this.rewardId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SeenRewardRow(')
          ..write('profileId: $profileId, ')
          ..write('rewardId: $rewardId, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(profileId, rewardId, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SeenRewardRow &&
          other.profileId == this.profileId &&
          other.rewardId == this.rewardId &&
          other.updatedAt == this.updatedAt);
}

class SeenRewardsCompanion extends UpdateCompanion<SeenRewardRow> {
  final Value<String> profileId;
  final Value<String> rewardId;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const SeenRewardsCompanion({
    this.profileId = const Value.absent(),
    this.rewardId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SeenRewardsCompanion.insert({
    required String profileId,
    required String rewardId,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : profileId = Value(profileId),
       rewardId = Value(rewardId),
       updatedAt = Value(updatedAt);
  static Insertable<SeenRewardRow> custom({
    Expression<String>? profileId,
    Expression<String>? rewardId,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (profileId != null) 'profile_id': profileId,
      if (rewardId != null) 'reward_id': rewardId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SeenRewardsCompanion copyWith({
    Value<String>? profileId,
    Value<String>? rewardId,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return SeenRewardsCompanion(
      profileId: profileId ?? this.profileId,
      rewardId: rewardId ?? this.rewardId,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (profileId.present) {
      map['profile_id'] = Variable<String>(profileId.value);
    }
    if (rewardId.present) {
      map['reward_id'] = Variable<String>(rewardId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SeenRewardsCompanion(')
          ..write('profileId: $profileId, ')
          ..write('rewardId: $rewardId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ScreenTimeDaysTable extends ScreenTimeDays
    with TableInfo<$ScreenTimeDaysTable, ScreenTimeDayRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScreenTimeDaysTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _profileIdMeta = const VerificationMeta(
    'profileId',
  );
  @override
  late final GeneratedColumn<String> profileId = GeneratedColumn<String>(
    'profile_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _secondsUsedMeta = const VerificationMeta(
    'secondsUsed',
  );
  @override
  late final GeneratedColumn<int> secondsUsed = GeneratedColumn<int>(
    'seconds_used',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _extraMinutesMeta = const VerificationMeta(
    'extraMinutes',
  );
  @override
  late final GeneratedColumn<int> extraMinutes = GeneratedColumn<int>(
    'extra_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _limitLiftedMeta = const VerificationMeta(
    'limitLifted',
  );
  @override
  late final GeneratedColumn<bool> limitLifted = GeneratedColumn<bool>(
    'limit_lifted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("limit_lifted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    profileId,
    day,
    secondsUsed,
    extraMinutes,
    limitLifted,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'screen_time_days';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScreenTimeDayRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('profile_id')) {
      context.handle(
        _profileIdMeta,
        profileId.isAcceptableOrUnknown(data['profile_id']!, _profileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_profileIdMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('seconds_used')) {
      context.handle(
        _secondsUsedMeta,
        secondsUsed.isAcceptableOrUnknown(
          data['seconds_used']!,
          _secondsUsedMeta,
        ),
      );
    }
    if (data.containsKey('extra_minutes')) {
      context.handle(
        _extraMinutesMeta,
        extraMinutes.isAcceptableOrUnknown(
          data['extra_minutes']!,
          _extraMinutesMeta,
        ),
      );
    }
    if (data.containsKey('limit_lifted')) {
      context.handle(
        _limitLiftedMeta,
        limitLifted.isAcceptableOrUnknown(
          data['limit_lifted']!,
          _limitLiftedMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {profileId, day};
  @override
  ScreenTimeDayRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScreenTimeDayRow(
      profileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}profile_id'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
      secondsUsed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seconds_used'],
      )!,
      extraMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}extra_minutes'],
      )!,
      limitLifted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}limit_lifted'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ScreenTimeDaysTable createAlias(String alias) {
    return $ScreenTimeDaysTable(attachedDatabase, alias);
  }
}

class ScreenTimeDayRow extends DataClass
    implements Insertable<ScreenTimeDayRow> {
  final String profileId;

  /// Local calendar day, `YYYY-MM-DD`.
  final String day;
  final int secondsUsed;

  /// Minutes a grown-up added to the limit for this day.
  final int extraMinutes;

  /// A grown-up lifted the limit for this day.
  final bool limitLifted;
  final DateTime updatedAt;
  const ScreenTimeDayRow({
    required this.profileId,
    required this.day,
    required this.secondsUsed,
    required this.extraMinutes,
    required this.limitLifted,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['profile_id'] = Variable<String>(profileId);
    map['day'] = Variable<String>(day);
    map['seconds_used'] = Variable<int>(secondsUsed);
    map['extra_minutes'] = Variable<int>(extraMinutes);
    map['limit_lifted'] = Variable<bool>(limitLifted);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ScreenTimeDaysCompanion toCompanion(bool nullToAbsent) {
    return ScreenTimeDaysCompanion(
      profileId: Value(profileId),
      day: Value(day),
      secondsUsed: Value(secondsUsed),
      extraMinutes: Value(extraMinutes),
      limitLifted: Value(limitLifted),
      updatedAt: Value(updatedAt),
    );
  }

  factory ScreenTimeDayRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScreenTimeDayRow(
      profileId: serializer.fromJson<String>(json['profileId']),
      day: serializer.fromJson<String>(json['day']),
      secondsUsed: serializer.fromJson<int>(json['secondsUsed']),
      extraMinutes: serializer.fromJson<int>(json['extraMinutes']),
      limitLifted: serializer.fromJson<bool>(json['limitLifted']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'profileId': serializer.toJson<String>(profileId),
      'day': serializer.toJson<String>(day),
      'secondsUsed': serializer.toJson<int>(secondsUsed),
      'extraMinutes': serializer.toJson<int>(extraMinutes),
      'limitLifted': serializer.toJson<bool>(limitLifted),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ScreenTimeDayRow copyWith({
    String? profileId,
    String? day,
    int? secondsUsed,
    int? extraMinutes,
    bool? limitLifted,
    DateTime? updatedAt,
  }) => ScreenTimeDayRow(
    profileId: profileId ?? this.profileId,
    day: day ?? this.day,
    secondsUsed: secondsUsed ?? this.secondsUsed,
    extraMinutes: extraMinutes ?? this.extraMinutes,
    limitLifted: limitLifted ?? this.limitLifted,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ScreenTimeDayRow copyWithCompanion(ScreenTimeDaysCompanion data) {
    return ScreenTimeDayRow(
      profileId: data.profileId.present ? data.profileId.value : this.profileId,
      day: data.day.present ? data.day.value : this.day,
      secondsUsed: data.secondsUsed.present
          ? data.secondsUsed.value
          : this.secondsUsed,
      extraMinutes: data.extraMinutes.present
          ? data.extraMinutes.value
          : this.extraMinutes,
      limitLifted: data.limitLifted.present
          ? data.limitLifted.value
          : this.limitLifted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScreenTimeDayRow(')
          ..write('profileId: $profileId, ')
          ..write('day: $day, ')
          ..write('secondsUsed: $secondsUsed, ')
          ..write('extraMinutes: $extraMinutes, ')
          ..write('limitLifted: $limitLifted, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    profileId,
    day,
    secondsUsed,
    extraMinutes,
    limitLifted,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScreenTimeDayRow &&
          other.profileId == this.profileId &&
          other.day == this.day &&
          other.secondsUsed == this.secondsUsed &&
          other.extraMinutes == this.extraMinutes &&
          other.limitLifted == this.limitLifted &&
          other.updatedAt == this.updatedAt);
}

class ScreenTimeDaysCompanion extends UpdateCompanion<ScreenTimeDayRow> {
  final Value<String> profileId;
  final Value<String> day;
  final Value<int> secondsUsed;
  final Value<int> extraMinutes;
  final Value<bool> limitLifted;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ScreenTimeDaysCompanion({
    this.profileId = const Value.absent(),
    this.day = const Value.absent(),
    this.secondsUsed = const Value.absent(),
    this.extraMinutes = const Value.absent(),
    this.limitLifted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScreenTimeDaysCompanion.insert({
    required String profileId,
    required String day,
    this.secondsUsed = const Value.absent(),
    this.extraMinutes = const Value.absent(),
    this.limitLifted = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : profileId = Value(profileId),
       day = Value(day),
       updatedAt = Value(updatedAt);
  static Insertable<ScreenTimeDayRow> custom({
    Expression<String>? profileId,
    Expression<String>? day,
    Expression<int>? secondsUsed,
    Expression<int>? extraMinutes,
    Expression<bool>? limitLifted,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (profileId != null) 'profile_id': profileId,
      if (day != null) 'day': day,
      if (secondsUsed != null) 'seconds_used': secondsUsed,
      if (extraMinutes != null) 'extra_minutes': extraMinutes,
      if (limitLifted != null) 'limit_lifted': limitLifted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScreenTimeDaysCompanion copyWith({
    Value<String>? profileId,
    Value<String>? day,
    Value<int>? secondsUsed,
    Value<int>? extraMinutes,
    Value<bool>? limitLifted,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ScreenTimeDaysCompanion(
      profileId: profileId ?? this.profileId,
      day: day ?? this.day,
      secondsUsed: secondsUsed ?? this.secondsUsed,
      extraMinutes: extraMinutes ?? this.extraMinutes,
      limitLifted: limitLifted ?? this.limitLifted,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (profileId.present) {
      map['profile_id'] = Variable<String>(profileId.value);
    }
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (secondsUsed.present) {
      map['seconds_used'] = Variable<int>(secondsUsed.value);
    }
    if (extraMinutes.present) {
      map['extra_minutes'] = Variable<int>(extraMinutes.value);
    }
    if (limitLifted.present) {
      map['limit_lifted'] = Variable<bool>(limitLifted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScreenTimeDaysCompanion(')
          ..write('profileId: $profileId, ')
          ..write('day: $day, ')
          ..write('secondsUsed: $secondsUsed, ')
          ..write('extraMinutes: $extraMinutes, ')
          ..write('limitLifted: $limitLifted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SavedGamesTable extends SavedGames
    with TableInfo<$SavedGamesTable, SavedGameRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavedGamesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _profileIdMeta = const VerificationMeta(
    'profileId',
  );
  @override
  late final GeneratedColumn<String> profileId = GeneratedColumn<String>(
    'profile_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _opponentIdMeta = const VerificationMeta(
    'opponentId',
  );
  @override
  late final GeneratedColumn<String> opponentId = GeneratedColumn<String>(
    'opponent_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _movesMeta = const VerificationMeta('moves');
  @override
  late final GeneratedColumn<String> moves = GeneratedColumn<String>(
    'moves',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    profileId,
    opponentId,
    moves,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_games';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedGameRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('profile_id')) {
      context.handle(
        _profileIdMeta,
        profileId.isAcceptableOrUnknown(data['profile_id']!, _profileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_profileIdMeta);
    }
    if (data.containsKey('opponent_id')) {
      context.handle(
        _opponentIdMeta,
        opponentId.isAcceptableOrUnknown(data['opponent_id']!, _opponentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_opponentIdMeta);
    }
    if (data.containsKey('moves')) {
      context.handle(
        _movesMeta,
        moves.isAcceptableOrUnknown(data['moves']!, _movesMeta),
      );
    } else if (isInserting) {
      context.missing(_movesMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {profileId, opponentId};
  @override
  SavedGameRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedGameRow(
      profileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}profile_id'],
      )!,
      opponentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}opponent_id'],
      )!,
      moves: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}moves'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SavedGamesTable createAlias(String alias) {
    return $SavedGamesTable(attachedDatabase, alias);
  }
}

class SavedGameRow extends DataClass implements Insertable<SavedGameRow> {
  final String profileId;
  final String opponentId;

  /// UCI moves from the initial position, separated by spaces. The child is
  /// always White.
  final String moves;
  final DateTime updatedAt;
  const SavedGameRow({
    required this.profileId,
    required this.opponentId,
    required this.moves,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['profile_id'] = Variable<String>(profileId);
    map['opponent_id'] = Variable<String>(opponentId);
    map['moves'] = Variable<String>(moves);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  SavedGamesCompanion toCompanion(bool nullToAbsent) {
    return SavedGamesCompanion(
      profileId: Value(profileId),
      opponentId: Value(opponentId),
      moves: Value(moves),
      updatedAt: Value(updatedAt),
    );
  }

  factory SavedGameRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedGameRow(
      profileId: serializer.fromJson<String>(json['profileId']),
      opponentId: serializer.fromJson<String>(json['opponentId']),
      moves: serializer.fromJson<String>(json['moves']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'profileId': serializer.toJson<String>(profileId),
      'opponentId': serializer.toJson<String>(opponentId),
      'moves': serializer.toJson<String>(moves),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  SavedGameRow copyWith({
    String? profileId,
    String? opponentId,
    String? moves,
    DateTime? updatedAt,
  }) => SavedGameRow(
    profileId: profileId ?? this.profileId,
    opponentId: opponentId ?? this.opponentId,
    moves: moves ?? this.moves,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SavedGameRow copyWithCompanion(SavedGamesCompanion data) {
    return SavedGameRow(
      profileId: data.profileId.present ? data.profileId.value : this.profileId,
      opponentId: data.opponentId.present
          ? data.opponentId.value
          : this.opponentId,
      moves: data.moves.present ? data.moves.value : this.moves,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedGameRow(')
          ..write('profileId: $profileId, ')
          ..write('opponentId: $opponentId, ')
          ..write('moves: $moves, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(profileId, opponentId, moves, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedGameRow &&
          other.profileId == this.profileId &&
          other.opponentId == this.opponentId &&
          other.moves == this.moves &&
          other.updatedAt == this.updatedAt);
}

class SavedGamesCompanion extends UpdateCompanion<SavedGameRow> {
  final Value<String> profileId;
  final Value<String> opponentId;
  final Value<String> moves;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const SavedGamesCompanion({
    this.profileId = const Value.absent(),
    this.opponentId = const Value.absent(),
    this.moves = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SavedGamesCompanion.insert({
    required String profileId,
    required String opponentId,
    required String moves,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : profileId = Value(profileId),
       opponentId = Value(opponentId),
       moves = Value(moves),
       updatedAt = Value(updatedAt);
  static Insertable<SavedGameRow> custom({
    Expression<String>? profileId,
    Expression<String>? opponentId,
    Expression<String>? moves,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (profileId != null) 'profile_id': profileId,
      if (opponentId != null) 'opponent_id': opponentId,
      if (moves != null) 'moves': moves,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SavedGamesCompanion copyWith({
    Value<String>? profileId,
    Value<String>? opponentId,
    Value<String>? moves,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return SavedGamesCompanion(
      profileId: profileId ?? this.profileId,
      opponentId: opponentId ?? this.opponentId,
      moves: moves ?? this.moves,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (profileId.present) {
      map['profile_id'] = Variable<String>(profileId.value);
    }
    if (opponentId.present) {
      map['opponent_id'] = Variable<String>(opponentId.value);
    }
    if (moves.present) {
      map['moves'] = Variable<String>(moves.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SavedGamesCompanion(')
          ..write('profileId: $profileId, ')
          ..write('opponentId: $opponentId, ')
          ..write('moves: $moves, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $LessonResultsTable lessonResults = $LessonResultsTable(this);
  late final $ProfileSettingsTable profileSettings = $ProfileSettingsTable(
    this,
  );
  late final $DailyQuestsTable dailyQuests = $DailyQuestsTable(this);
  late final $SeenRewardsTable seenRewards = $SeenRewardsTable(this);
  late final $ScreenTimeDaysTable screenTimeDays = $ScreenTimeDaysTable(this);
  late final $SavedGamesTable savedGames = $SavedGamesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    lessonResults,
    profileSettings,
    dailyQuests,
    seenRewards,
    screenTimeDays,
    savedGames,
  ];
}

typedef $$LessonResultsTableCreateCompanionBuilder =
    LessonResultsCompanion Function({
      required String profileId,
      required String lessonId,
      required int bestStars,
      required DateTime completedAt,
      Value<int> attempts,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$LessonResultsTableUpdateCompanionBuilder =
    LessonResultsCompanion Function({
      Value<String> profileId,
      Value<String> lessonId,
      Value<int> bestStars,
      Value<DateTime> completedAt,
      Value<int> attempts,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$LessonResultsTableFilterComposer
    extends Composer<_$AppDatabase, $LessonResultsTable> {
  $$LessonResultsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get profileId => $composableBuilder(
    column: $table.profileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lessonId => $composableBuilder(
    column: $table.lessonId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bestStars => $composableBuilder(
    column: $table.bestStars,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LessonResultsTableOrderingComposer
    extends Composer<_$AppDatabase, $LessonResultsTable> {
  $$LessonResultsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get profileId => $composableBuilder(
    column: $table.profileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lessonId => $composableBuilder(
    column: $table.lessonId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bestStars => $composableBuilder(
    column: $table.bestStars,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LessonResultsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LessonResultsTable> {
  $$LessonResultsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get profileId =>
      $composableBuilder(column: $table.profileId, builder: (column) => column);

  GeneratedColumn<String> get lessonId =>
      $composableBuilder(column: $table.lessonId, builder: (column) => column);

  GeneratedColumn<int> get bestStars =>
      $composableBuilder(column: $table.bestStars, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LessonResultsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LessonResultsTable,
          LessonResultRow,
          $$LessonResultsTableFilterComposer,
          $$LessonResultsTableOrderingComposer,
          $$LessonResultsTableAnnotationComposer,
          $$LessonResultsTableCreateCompanionBuilder,
          $$LessonResultsTableUpdateCompanionBuilder,
          (
            LessonResultRow,
            BaseReferences<_$AppDatabase, $LessonResultsTable, LessonResultRow>,
          ),
          LessonResultRow,
          PrefetchHooks Function()
        > {
  $$LessonResultsTableTableManager(_$AppDatabase db, $LessonResultsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LessonResultsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LessonResultsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LessonResultsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> profileId = const Value.absent(),
                Value<String> lessonId = const Value.absent(),
                Value<int> bestStars = const Value.absent(),
                Value<DateTime> completedAt = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LessonResultsCompanion(
                profileId: profileId,
                lessonId: lessonId,
                bestStars: bestStars,
                completedAt: completedAt,
                attempts: attempts,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String profileId,
                required String lessonId,
                required int bestStars,
                required DateTime completedAt,
                Value<int> attempts = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LessonResultsCompanion.insert(
                profileId: profileId,
                lessonId: lessonId,
                bestStars: bestStars,
                completedAt: completedAt,
                attempts: attempts,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LessonResultsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LessonResultsTable,
      LessonResultRow,
      $$LessonResultsTableFilterComposer,
      $$LessonResultsTableOrderingComposer,
      $$LessonResultsTableAnnotationComposer,
      $$LessonResultsTableCreateCompanionBuilder,
      $$LessonResultsTableUpdateCompanionBuilder,
      (
        LessonResultRow,
        BaseReferences<_$AppDatabase, $LessonResultsTable, LessonResultRow>,
      ),
      LessonResultRow,
      PrefetchHooks Function()
    >;
typedef $$ProfileSettingsTableCreateCompanionBuilder =
    ProfileSettingsCompanion Function({
      required String profileId,
      Value<AgeMode> ageMode,
      Value<bool> subtitles,
      Value<bool> mapGreeted,
      Value<String?> languageCode,
      Value<ForestAnimal?> animal,
      Value<bool> onboarded,
      Value<String?> costume,
      Value<String?> boardTheme,
      Value<bool> classicPieces,
      Value<bool> coordinates,
      Value<String?> nickname,
      Value<bool> sounds,
      Value<bool> voice,
      Value<int?> dailyLimitMinutes,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$ProfileSettingsTableUpdateCompanionBuilder =
    ProfileSettingsCompanion Function({
      Value<String> profileId,
      Value<AgeMode> ageMode,
      Value<bool> subtitles,
      Value<bool> mapGreeted,
      Value<String?> languageCode,
      Value<ForestAnimal?> animal,
      Value<bool> onboarded,
      Value<String?> costume,
      Value<String?> boardTheme,
      Value<bool> classicPieces,
      Value<bool> coordinates,
      Value<String?> nickname,
      Value<bool> sounds,
      Value<bool> voice,
      Value<int?> dailyLimitMinutes,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$ProfileSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $ProfileSettingsTable> {
  $$ProfileSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get profileId => $composableBuilder(
    column: $table.profileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<AgeMode, AgeMode, String> get ageMode =>
      $composableBuilder(
        column: $table.ageMode,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get subtitles => $composableBuilder(
    column: $table.subtitles,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get mapGreeted => $composableBuilder(
    column: $table.mapGreeted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get languageCode => $composableBuilder(
    column: $table.languageCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ForestAnimal?, ForestAnimal, String>
  get animal => $composableBuilder(
    column: $table.animal,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get onboarded => $composableBuilder(
    column: $table.onboarded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get costume => $composableBuilder(
    column: $table.costume,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get boardTheme => $composableBuilder(
    column: $table.boardTheme,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get classicPieces => $composableBuilder(
    column: $table.classicPieces,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get coordinates => $composableBuilder(
    column: $table.coordinates,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nickname => $composableBuilder(
    column: $table.nickname,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get sounds => $composableBuilder(
    column: $table.sounds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get voice => $composableBuilder(
    column: $table.voice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dailyLimitMinutes => $composableBuilder(
    column: $table.dailyLimitMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProfileSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $ProfileSettingsTable> {
  $$ProfileSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get profileId => $composableBuilder(
    column: $table.profileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ageMode => $composableBuilder(
    column: $table.ageMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get subtitles => $composableBuilder(
    column: $table.subtitles,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get mapGreeted => $composableBuilder(
    column: $table.mapGreeted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get languageCode => $composableBuilder(
    column: $table.languageCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get animal => $composableBuilder(
    column: $table.animal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get onboarded => $composableBuilder(
    column: $table.onboarded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get costume => $composableBuilder(
    column: $table.costume,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get boardTheme => $composableBuilder(
    column: $table.boardTheme,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get classicPieces => $composableBuilder(
    column: $table.classicPieces,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get coordinates => $composableBuilder(
    column: $table.coordinates,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nickname => $composableBuilder(
    column: $table.nickname,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get sounds => $composableBuilder(
    column: $table.sounds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get voice => $composableBuilder(
    column: $table.voice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dailyLimitMinutes => $composableBuilder(
    column: $table.dailyLimitMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProfileSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProfileSettingsTable> {
  $$ProfileSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get profileId =>
      $composableBuilder(column: $table.profileId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AgeMode, String> get ageMode =>
      $composableBuilder(column: $table.ageMode, builder: (column) => column);

  GeneratedColumn<bool> get subtitles =>
      $composableBuilder(column: $table.subtitles, builder: (column) => column);

  GeneratedColumn<bool> get mapGreeted => $composableBuilder(
    column: $table.mapGreeted,
    builder: (column) => column,
  );

  GeneratedColumn<String> get languageCode => $composableBuilder(
    column: $table.languageCode,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<ForestAnimal?, String> get animal =>
      $composableBuilder(column: $table.animal, builder: (column) => column);

  GeneratedColumn<bool> get onboarded =>
      $composableBuilder(column: $table.onboarded, builder: (column) => column);

  GeneratedColumn<String> get costume =>
      $composableBuilder(column: $table.costume, builder: (column) => column);

  GeneratedColumn<String> get boardTheme => $composableBuilder(
    column: $table.boardTheme,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get classicPieces => $composableBuilder(
    column: $table.classicPieces,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get coordinates => $composableBuilder(
    column: $table.coordinates,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nickname =>
      $composableBuilder(column: $table.nickname, builder: (column) => column);

  GeneratedColumn<bool> get sounds =>
      $composableBuilder(column: $table.sounds, builder: (column) => column);

  GeneratedColumn<bool> get voice =>
      $composableBuilder(column: $table.voice, builder: (column) => column);

  GeneratedColumn<int> get dailyLimitMinutes => $composableBuilder(
    column: $table.dailyLimitMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ProfileSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProfileSettingsTable,
          ProfileSettingsRow,
          $$ProfileSettingsTableFilterComposer,
          $$ProfileSettingsTableOrderingComposer,
          $$ProfileSettingsTableAnnotationComposer,
          $$ProfileSettingsTableCreateCompanionBuilder,
          $$ProfileSettingsTableUpdateCompanionBuilder,
          (
            ProfileSettingsRow,
            BaseReferences<
              _$AppDatabase,
              $ProfileSettingsTable,
              ProfileSettingsRow
            >,
          ),
          ProfileSettingsRow,
          PrefetchHooks Function()
        > {
  $$ProfileSettingsTableTableManager(
    _$AppDatabase db,
    $ProfileSettingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProfileSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProfileSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProfileSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> profileId = const Value.absent(),
                Value<AgeMode> ageMode = const Value.absent(),
                Value<bool> subtitles = const Value.absent(),
                Value<bool> mapGreeted = const Value.absent(),
                Value<String?> languageCode = const Value.absent(),
                Value<ForestAnimal?> animal = const Value.absent(),
                Value<bool> onboarded = const Value.absent(),
                Value<String?> costume = const Value.absent(),
                Value<String?> boardTheme = const Value.absent(),
                Value<bool> classicPieces = const Value.absent(),
                Value<bool> coordinates = const Value.absent(),
                Value<String?> nickname = const Value.absent(),
                Value<bool> sounds = const Value.absent(),
                Value<bool> voice = const Value.absent(),
                Value<int?> dailyLimitMinutes = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProfileSettingsCompanion(
                profileId: profileId,
                ageMode: ageMode,
                subtitles: subtitles,
                mapGreeted: mapGreeted,
                languageCode: languageCode,
                animal: animal,
                onboarded: onboarded,
                costume: costume,
                boardTheme: boardTheme,
                classicPieces: classicPieces,
                coordinates: coordinates,
                nickname: nickname,
                sounds: sounds,
                voice: voice,
                dailyLimitMinutes: dailyLimitMinutes,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String profileId,
                Value<AgeMode> ageMode = const Value.absent(),
                Value<bool> subtitles = const Value.absent(),
                Value<bool> mapGreeted = const Value.absent(),
                Value<String?> languageCode = const Value.absent(),
                Value<ForestAnimal?> animal = const Value.absent(),
                Value<bool> onboarded = const Value.absent(),
                Value<String?> costume = const Value.absent(),
                Value<String?> boardTheme = const Value.absent(),
                Value<bool> classicPieces = const Value.absent(),
                Value<bool> coordinates = const Value.absent(),
                Value<String?> nickname = const Value.absent(),
                Value<bool> sounds = const Value.absent(),
                Value<bool> voice = const Value.absent(),
                Value<int?> dailyLimitMinutes = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ProfileSettingsCompanion.insert(
                profileId: profileId,
                ageMode: ageMode,
                subtitles: subtitles,
                mapGreeted: mapGreeted,
                languageCode: languageCode,
                animal: animal,
                onboarded: onboarded,
                costume: costume,
                boardTheme: boardTheme,
                classicPieces: classicPieces,
                coordinates: coordinates,
                nickname: nickname,
                sounds: sounds,
                voice: voice,
                dailyLimitMinutes: dailyLimitMinutes,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProfileSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProfileSettingsTable,
      ProfileSettingsRow,
      $$ProfileSettingsTableFilterComposer,
      $$ProfileSettingsTableOrderingComposer,
      $$ProfileSettingsTableAnnotationComposer,
      $$ProfileSettingsTableCreateCompanionBuilder,
      $$ProfileSettingsTableUpdateCompanionBuilder,
      (
        ProfileSettingsRow,
        BaseReferences<
          _$AppDatabase,
          $ProfileSettingsTable,
          ProfileSettingsRow
        >,
      ),
      ProfileSettingsRow,
      PrefetchHooks Function()
    >;
typedef $$DailyQuestsTableCreateCompanionBuilder =
    DailyQuestsCompanion Function({
      required String profileId,
      required String day,
      required String levelId,
      Value<DateTime?> completedAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$DailyQuestsTableUpdateCompanionBuilder =
    DailyQuestsCompanion Function({
      Value<String> profileId,
      Value<String> day,
      Value<String> levelId,
      Value<DateTime?> completedAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$DailyQuestsTableFilterComposer
    extends Composer<_$AppDatabase, $DailyQuestsTable> {
  $$DailyQuestsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get profileId => $composableBuilder(
    column: $table.profileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get levelId => $composableBuilder(
    column: $table.levelId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DailyQuestsTableOrderingComposer
    extends Composer<_$AppDatabase, $DailyQuestsTable> {
  $$DailyQuestsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get profileId => $composableBuilder(
    column: $table.profileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get levelId => $composableBuilder(
    column: $table.levelId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DailyQuestsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DailyQuestsTable> {
  $$DailyQuestsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get profileId =>
      $composableBuilder(column: $table.profileId, builder: (column) => column);

  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<String> get levelId =>
      $composableBuilder(column: $table.levelId, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$DailyQuestsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DailyQuestsTable,
          DailyQuestRow,
          $$DailyQuestsTableFilterComposer,
          $$DailyQuestsTableOrderingComposer,
          $$DailyQuestsTableAnnotationComposer,
          $$DailyQuestsTableCreateCompanionBuilder,
          $$DailyQuestsTableUpdateCompanionBuilder,
          (
            DailyQuestRow,
            BaseReferences<_$AppDatabase, $DailyQuestsTable, DailyQuestRow>,
          ),
          DailyQuestRow,
          PrefetchHooks Function()
        > {
  $$DailyQuestsTableTableManager(_$AppDatabase db, $DailyQuestsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DailyQuestsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DailyQuestsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DailyQuestsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> profileId = const Value.absent(),
                Value<String> day = const Value.absent(),
                Value<String> levelId = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailyQuestsCompanion(
                profileId: profileId,
                day: day,
                levelId: levelId,
                completedAt: completedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String profileId,
                required String day,
                required String levelId,
                Value<DateTime?> completedAt = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => DailyQuestsCompanion.insert(
                profileId: profileId,
                day: day,
                levelId: levelId,
                completedAt: completedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DailyQuestsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DailyQuestsTable,
      DailyQuestRow,
      $$DailyQuestsTableFilterComposer,
      $$DailyQuestsTableOrderingComposer,
      $$DailyQuestsTableAnnotationComposer,
      $$DailyQuestsTableCreateCompanionBuilder,
      $$DailyQuestsTableUpdateCompanionBuilder,
      (
        DailyQuestRow,
        BaseReferences<_$AppDatabase, $DailyQuestsTable, DailyQuestRow>,
      ),
      DailyQuestRow,
      PrefetchHooks Function()
    >;
typedef $$SeenRewardsTableCreateCompanionBuilder =
    SeenRewardsCompanion Function({
      required String profileId,
      required String rewardId,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$SeenRewardsTableUpdateCompanionBuilder =
    SeenRewardsCompanion Function({
      Value<String> profileId,
      Value<String> rewardId,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$SeenRewardsTableFilterComposer
    extends Composer<_$AppDatabase, $SeenRewardsTable> {
  $$SeenRewardsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get profileId => $composableBuilder(
    column: $table.profileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rewardId => $composableBuilder(
    column: $table.rewardId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SeenRewardsTableOrderingComposer
    extends Composer<_$AppDatabase, $SeenRewardsTable> {
  $$SeenRewardsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get profileId => $composableBuilder(
    column: $table.profileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rewardId => $composableBuilder(
    column: $table.rewardId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SeenRewardsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SeenRewardsTable> {
  $$SeenRewardsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get profileId =>
      $composableBuilder(column: $table.profileId, builder: (column) => column);

  GeneratedColumn<String> get rewardId =>
      $composableBuilder(column: $table.rewardId, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SeenRewardsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SeenRewardsTable,
          SeenRewardRow,
          $$SeenRewardsTableFilterComposer,
          $$SeenRewardsTableOrderingComposer,
          $$SeenRewardsTableAnnotationComposer,
          $$SeenRewardsTableCreateCompanionBuilder,
          $$SeenRewardsTableUpdateCompanionBuilder,
          (
            SeenRewardRow,
            BaseReferences<_$AppDatabase, $SeenRewardsTable, SeenRewardRow>,
          ),
          SeenRewardRow,
          PrefetchHooks Function()
        > {
  $$SeenRewardsTableTableManager(_$AppDatabase db, $SeenRewardsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SeenRewardsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SeenRewardsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SeenRewardsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> profileId = const Value.absent(),
                Value<String> rewardId = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SeenRewardsCompanion(
                profileId: profileId,
                rewardId: rewardId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String profileId,
                required String rewardId,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SeenRewardsCompanion.insert(
                profileId: profileId,
                rewardId: rewardId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SeenRewardsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SeenRewardsTable,
      SeenRewardRow,
      $$SeenRewardsTableFilterComposer,
      $$SeenRewardsTableOrderingComposer,
      $$SeenRewardsTableAnnotationComposer,
      $$SeenRewardsTableCreateCompanionBuilder,
      $$SeenRewardsTableUpdateCompanionBuilder,
      (
        SeenRewardRow,
        BaseReferences<_$AppDatabase, $SeenRewardsTable, SeenRewardRow>,
      ),
      SeenRewardRow,
      PrefetchHooks Function()
    >;
typedef $$ScreenTimeDaysTableCreateCompanionBuilder =
    ScreenTimeDaysCompanion Function({
      required String profileId,
      required String day,
      Value<int> secondsUsed,
      Value<int> extraMinutes,
      Value<bool> limitLifted,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$ScreenTimeDaysTableUpdateCompanionBuilder =
    ScreenTimeDaysCompanion Function({
      Value<String> profileId,
      Value<String> day,
      Value<int> secondsUsed,
      Value<int> extraMinutes,
      Value<bool> limitLifted,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$ScreenTimeDaysTableFilterComposer
    extends Composer<_$AppDatabase, $ScreenTimeDaysTable> {
  $$ScreenTimeDaysTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get profileId => $composableBuilder(
    column: $table.profileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get secondsUsed => $composableBuilder(
    column: $table.secondsUsed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get extraMinutes => $composableBuilder(
    column: $table.extraMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get limitLifted => $composableBuilder(
    column: $table.limitLifted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ScreenTimeDaysTableOrderingComposer
    extends Composer<_$AppDatabase, $ScreenTimeDaysTable> {
  $$ScreenTimeDaysTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get profileId => $composableBuilder(
    column: $table.profileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get secondsUsed => $composableBuilder(
    column: $table.secondsUsed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get extraMinutes => $composableBuilder(
    column: $table.extraMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get limitLifted => $composableBuilder(
    column: $table.limitLifted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ScreenTimeDaysTableAnnotationComposer
    extends Composer<_$AppDatabase, $ScreenTimeDaysTable> {
  $$ScreenTimeDaysTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get profileId =>
      $composableBuilder(column: $table.profileId, builder: (column) => column);

  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<int> get secondsUsed => $composableBuilder(
    column: $table.secondsUsed,
    builder: (column) => column,
  );

  GeneratedColumn<int> get extraMinutes => $composableBuilder(
    column: $table.extraMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get limitLifted => $composableBuilder(
    column: $table.limitLifted,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ScreenTimeDaysTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ScreenTimeDaysTable,
          ScreenTimeDayRow,
          $$ScreenTimeDaysTableFilterComposer,
          $$ScreenTimeDaysTableOrderingComposer,
          $$ScreenTimeDaysTableAnnotationComposer,
          $$ScreenTimeDaysTableCreateCompanionBuilder,
          $$ScreenTimeDaysTableUpdateCompanionBuilder,
          (
            ScreenTimeDayRow,
            BaseReferences<
              _$AppDatabase,
              $ScreenTimeDaysTable,
              ScreenTimeDayRow
            >,
          ),
          ScreenTimeDayRow,
          PrefetchHooks Function()
        > {
  $$ScreenTimeDaysTableTableManager(
    _$AppDatabase db,
    $ScreenTimeDaysTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ScreenTimeDaysTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ScreenTimeDaysTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ScreenTimeDaysTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> profileId = const Value.absent(),
                Value<String> day = const Value.absent(),
                Value<int> secondsUsed = const Value.absent(),
                Value<int> extraMinutes = const Value.absent(),
                Value<bool> limitLifted = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScreenTimeDaysCompanion(
                profileId: profileId,
                day: day,
                secondsUsed: secondsUsed,
                extraMinutes: extraMinutes,
                limitLifted: limitLifted,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String profileId,
                required String day,
                Value<int> secondsUsed = const Value.absent(),
                Value<int> extraMinutes = const Value.absent(),
                Value<bool> limitLifted = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ScreenTimeDaysCompanion.insert(
                profileId: profileId,
                day: day,
                secondsUsed: secondsUsed,
                extraMinutes: extraMinutes,
                limitLifted: limitLifted,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ScreenTimeDaysTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ScreenTimeDaysTable,
      ScreenTimeDayRow,
      $$ScreenTimeDaysTableFilterComposer,
      $$ScreenTimeDaysTableOrderingComposer,
      $$ScreenTimeDaysTableAnnotationComposer,
      $$ScreenTimeDaysTableCreateCompanionBuilder,
      $$ScreenTimeDaysTableUpdateCompanionBuilder,
      (
        ScreenTimeDayRow,
        BaseReferences<_$AppDatabase, $ScreenTimeDaysTable, ScreenTimeDayRow>,
      ),
      ScreenTimeDayRow,
      PrefetchHooks Function()
    >;
typedef $$SavedGamesTableCreateCompanionBuilder =
    SavedGamesCompanion Function({
      required String profileId,
      required String opponentId,
      required String moves,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$SavedGamesTableUpdateCompanionBuilder =
    SavedGamesCompanion Function({
      Value<String> profileId,
      Value<String> opponentId,
      Value<String> moves,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$SavedGamesTableFilterComposer
    extends Composer<_$AppDatabase, $SavedGamesTable> {
  $$SavedGamesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get profileId => $composableBuilder(
    column: $table.profileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get opponentId => $composableBuilder(
    column: $table.opponentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get moves => $composableBuilder(
    column: $table.moves,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SavedGamesTableOrderingComposer
    extends Composer<_$AppDatabase, $SavedGamesTable> {
  $$SavedGamesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get profileId => $composableBuilder(
    column: $table.profileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get opponentId => $composableBuilder(
    column: $table.opponentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get moves => $composableBuilder(
    column: $table.moves,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SavedGamesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SavedGamesTable> {
  $$SavedGamesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get profileId =>
      $composableBuilder(column: $table.profileId, builder: (column) => column);

  GeneratedColumn<String> get opponentId => $composableBuilder(
    column: $table.opponentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get moves =>
      $composableBuilder(column: $table.moves, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SavedGamesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SavedGamesTable,
          SavedGameRow,
          $$SavedGamesTableFilterComposer,
          $$SavedGamesTableOrderingComposer,
          $$SavedGamesTableAnnotationComposer,
          $$SavedGamesTableCreateCompanionBuilder,
          $$SavedGamesTableUpdateCompanionBuilder,
          (
            SavedGameRow,
            BaseReferences<_$AppDatabase, $SavedGamesTable, SavedGameRow>,
          ),
          SavedGameRow,
          PrefetchHooks Function()
        > {
  $$SavedGamesTableTableManager(_$AppDatabase db, $SavedGamesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SavedGamesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SavedGamesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SavedGamesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> profileId = const Value.absent(),
                Value<String> opponentId = const Value.absent(),
                Value<String> moves = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SavedGamesCompanion(
                profileId: profileId,
                opponentId: opponentId,
                moves: moves,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String profileId,
                required String opponentId,
                required String moves,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SavedGamesCompanion.insert(
                profileId: profileId,
                opponentId: opponentId,
                moves: moves,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SavedGamesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SavedGamesTable,
      SavedGameRow,
      $$SavedGamesTableFilterComposer,
      $$SavedGamesTableOrderingComposer,
      $$SavedGamesTableAnnotationComposer,
      $$SavedGamesTableCreateCompanionBuilder,
      $$SavedGamesTableUpdateCompanionBuilder,
      (
        SavedGameRow,
        BaseReferences<_$AppDatabase, $SavedGamesTable, SavedGameRow>,
      ),
      SavedGameRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$LessonResultsTableTableManager get lessonResults =>
      $$LessonResultsTableTableManager(_db, _db.lessonResults);
  $$ProfileSettingsTableTableManager get profileSettings =>
      $$ProfileSettingsTableTableManager(_db, _db.profileSettings);
  $$DailyQuestsTableTableManager get dailyQuests =>
      $$DailyQuestsTableTableManager(_db, _db.dailyQuests);
  $$SeenRewardsTableTableManager get seenRewards =>
      $$SeenRewardsTableTableManager(_db, _db.seenRewards);
  $$ScreenTimeDaysTableTableManager get screenTimeDays =>
      $$ScreenTimeDaysTableTableManager(_db, _db.screenTimeDays);
  $$SavedGamesTableTableManager get savedGames =>
      $$SavedGamesTableTableManager(_db, _db.savedGames);
}
