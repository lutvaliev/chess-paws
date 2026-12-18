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
  final DateTime updatedAt;
  const ProfileSettingsRow({
    required this.profileId,
    required this.ageMode,
    required this.subtitles,
    required this.mapGreeted,
    this.languageCode,
    this.animal,
    required this.onboarded,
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
    DateTime? updatedAt,
  }) => ProfileSettingsRow(
    profileId: profileId ?? this.profileId,
    ageMode: ageMode ?? this.ageMode,
    subtitles: subtitles ?? this.subtitles,
    mapGreeted: mapGreeted ?? this.mapGreeted,
    languageCode: languageCode.present ? languageCode.value : this.languageCode,
    animal: animal.present ? animal.value : this.animal,
    onboarded: onboarded ?? this.onboarded,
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
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    lessonResults,
    profileSettings,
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

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$LessonResultsTableTableManager get lessonResults =>
      $$LessonResultsTableTableManager(_db, _db.lessonResults);
  $$ProfileSettingsTableTableManager get profileSettings =>
      $$ProfileSettingsTableTableManager(_db, _db.profileSettings);
}
