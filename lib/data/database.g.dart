// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $SleepSessionsTable extends SleepSessions
    with TableInfo<$SleepSessionsTable, SleepSessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SleepSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _startUtcMeta = const VerificationMeta(
    'startUtc',
  );
  @override
  late final GeneratedColumn<DateTime> startUtc = GeneratedColumn<DateTime>(
    'start_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endUtcMeta = const VerificationMeta('endUtc');
  @override
  late final GeneratedColumn<DateTime> endUtc = GeneratedColumn<DateTime>(
    'end_utc',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localOffsetMinMeta = const VerificationMeta(
    'localOffsetMin',
  );
  @override
  late final GeneratedColumn<int> localOffsetMin = GeneratedColumn<int>(
    'local_offset_min',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SessionType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SessionType>($SleepSessionsTable.$convertertype);
  static const VerificationMeta _goalMinutesMeta = const VerificationMeta(
    'goalMinutes',
  );
  @override
  late final GeneratedColumn<int> goalMinutes = GeneratedColumn<int>(
    'goal_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scoreMeta = const VerificationMeta('score');
  @override
  late final GeneratedColumn<int> score = GeneratedColumn<int>(
    'score',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scoreBreakdownMeta = const VerificationMeta(
    'scoreBreakdown',
  );
  @override
  late final GeneratedColumn<String> scoreBreakdown = GeneratedColumn<String>(
    'score_breakdown',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    startUtc,
    endUtc,
    localOffsetMin,
    type,
    goalMinutes,
    score,
    scoreBreakdown,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sleep_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SleepSessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('start_utc')) {
      context.handle(
        _startUtcMeta,
        startUtc.isAcceptableOrUnknown(data['start_utc']!, _startUtcMeta),
      );
    } else if (isInserting) {
      context.missing(_startUtcMeta);
    }
    if (data.containsKey('end_utc')) {
      context.handle(
        _endUtcMeta,
        endUtc.isAcceptableOrUnknown(data['end_utc']!, _endUtcMeta),
      );
    }
    if (data.containsKey('local_offset_min')) {
      context.handle(
        _localOffsetMinMeta,
        localOffsetMin.isAcceptableOrUnknown(
          data['local_offset_min']!,
          _localOffsetMinMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_localOffsetMinMeta);
    }
    if (data.containsKey('goal_minutes')) {
      context.handle(
        _goalMinutesMeta,
        goalMinutes.isAcceptableOrUnknown(
          data['goal_minutes']!,
          _goalMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_goalMinutesMeta);
    }
    if (data.containsKey('score')) {
      context.handle(
        _scoreMeta,
        score.isAcceptableOrUnknown(data['score']!, _scoreMeta),
      );
    }
    if (data.containsKey('score_breakdown')) {
      context.handle(
        _scoreBreakdownMeta,
        scoreBreakdown.isAcceptableOrUnknown(
          data['score_breakdown']!,
          _scoreBreakdownMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SleepSessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SleepSessionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      startUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_utc'],
      )!,
      endUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}end_utc'],
      ),
      localOffsetMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_offset_min'],
      )!,
      type: $SleepSessionsTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      goalMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}goal_minutes'],
      )!,
      score: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}score'],
      ),
      scoreBreakdown: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}score_breakdown'],
      ),
    );
  }

  @override
  $SleepSessionsTable createAlias(String alias) {
    return $SleepSessionsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SessionType, String, String> $convertertype =
      const EnumNameConverter<SessionType>(SessionType.values);
}

class SleepSessionRow extends DataClass implements Insertable<SleepSessionRow> {
  final int id;
  final DateTime startUtc;
  final DateTime? endUtc;
  final int localOffsetMin;
  final SessionType type;
  final int goalMinutes;
  final int? score;
  final String? scoreBreakdown;
  const SleepSessionRow({
    required this.id,
    required this.startUtc,
    this.endUtc,
    required this.localOffsetMin,
    required this.type,
    required this.goalMinutes,
    this.score,
    this.scoreBreakdown,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['start_utc'] = Variable<DateTime>(startUtc);
    if (!nullToAbsent || endUtc != null) {
      map['end_utc'] = Variable<DateTime>(endUtc);
    }
    map['local_offset_min'] = Variable<int>(localOffsetMin);
    {
      map['type'] = Variable<String>(
        $SleepSessionsTable.$convertertype.toSql(type),
      );
    }
    map['goal_minutes'] = Variable<int>(goalMinutes);
    if (!nullToAbsent || score != null) {
      map['score'] = Variable<int>(score);
    }
    if (!nullToAbsent || scoreBreakdown != null) {
      map['score_breakdown'] = Variable<String>(scoreBreakdown);
    }
    return map;
  }

  SleepSessionsCompanion toCompanion(bool nullToAbsent) {
    return SleepSessionsCompanion(
      id: Value(id),
      startUtc: Value(startUtc),
      endUtc: endUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(endUtc),
      localOffsetMin: Value(localOffsetMin),
      type: Value(type),
      goalMinutes: Value(goalMinutes),
      score: score == null && nullToAbsent
          ? const Value.absent()
          : Value(score),
      scoreBreakdown: scoreBreakdown == null && nullToAbsent
          ? const Value.absent()
          : Value(scoreBreakdown),
    );
  }

  factory SleepSessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SleepSessionRow(
      id: serializer.fromJson<int>(json['id']),
      startUtc: serializer.fromJson<DateTime>(json['startUtc']),
      endUtc: serializer.fromJson<DateTime?>(json['endUtc']),
      localOffsetMin: serializer.fromJson<int>(json['localOffsetMin']),
      type: $SleepSessionsTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      goalMinutes: serializer.fromJson<int>(json['goalMinutes']),
      score: serializer.fromJson<int?>(json['score']),
      scoreBreakdown: serializer.fromJson<String?>(json['scoreBreakdown']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'startUtc': serializer.toJson<DateTime>(startUtc),
      'endUtc': serializer.toJson<DateTime?>(endUtc),
      'localOffsetMin': serializer.toJson<int>(localOffsetMin),
      'type': serializer.toJson<String>(
        $SleepSessionsTable.$convertertype.toJson(type),
      ),
      'goalMinutes': serializer.toJson<int>(goalMinutes),
      'score': serializer.toJson<int?>(score),
      'scoreBreakdown': serializer.toJson<String?>(scoreBreakdown),
    };
  }

  SleepSessionRow copyWith({
    int? id,
    DateTime? startUtc,
    Value<DateTime?> endUtc = const Value.absent(),
    int? localOffsetMin,
    SessionType? type,
    int? goalMinutes,
    Value<int?> score = const Value.absent(),
    Value<String?> scoreBreakdown = const Value.absent(),
  }) => SleepSessionRow(
    id: id ?? this.id,
    startUtc: startUtc ?? this.startUtc,
    endUtc: endUtc.present ? endUtc.value : this.endUtc,
    localOffsetMin: localOffsetMin ?? this.localOffsetMin,
    type: type ?? this.type,
    goalMinutes: goalMinutes ?? this.goalMinutes,
    score: score.present ? score.value : this.score,
    scoreBreakdown: scoreBreakdown.present
        ? scoreBreakdown.value
        : this.scoreBreakdown,
  );
  SleepSessionRow copyWithCompanion(SleepSessionsCompanion data) {
    return SleepSessionRow(
      id: data.id.present ? data.id.value : this.id,
      startUtc: data.startUtc.present ? data.startUtc.value : this.startUtc,
      endUtc: data.endUtc.present ? data.endUtc.value : this.endUtc,
      localOffsetMin: data.localOffsetMin.present
          ? data.localOffsetMin.value
          : this.localOffsetMin,
      type: data.type.present ? data.type.value : this.type,
      goalMinutes: data.goalMinutes.present
          ? data.goalMinutes.value
          : this.goalMinutes,
      score: data.score.present ? data.score.value : this.score,
      scoreBreakdown: data.scoreBreakdown.present
          ? data.scoreBreakdown.value
          : this.scoreBreakdown,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SleepSessionRow(')
          ..write('id: $id, ')
          ..write('startUtc: $startUtc, ')
          ..write('endUtc: $endUtc, ')
          ..write('localOffsetMin: $localOffsetMin, ')
          ..write('type: $type, ')
          ..write('goalMinutes: $goalMinutes, ')
          ..write('score: $score, ')
          ..write('scoreBreakdown: $scoreBreakdown')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    startUtc,
    endUtc,
    localOffsetMin,
    type,
    goalMinutes,
    score,
    scoreBreakdown,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SleepSessionRow &&
          other.id == this.id &&
          other.startUtc == this.startUtc &&
          other.endUtc == this.endUtc &&
          other.localOffsetMin == this.localOffsetMin &&
          other.type == this.type &&
          other.goalMinutes == this.goalMinutes &&
          other.score == this.score &&
          other.scoreBreakdown == this.scoreBreakdown);
}

class SleepSessionsCompanion extends UpdateCompanion<SleepSessionRow> {
  final Value<int> id;
  final Value<DateTime> startUtc;
  final Value<DateTime?> endUtc;
  final Value<int> localOffsetMin;
  final Value<SessionType> type;
  final Value<int> goalMinutes;
  final Value<int?> score;
  final Value<String?> scoreBreakdown;
  const SleepSessionsCompanion({
    this.id = const Value.absent(),
    this.startUtc = const Value.absent(),
    this.endUtc = const Value.absent(),
    this.localOffsetMin = const Value.absent(),
    this.type = const Value.absent(),
    this.goalMinutes = const Value.absent(),
    this.score = const Value.absent(),
    this.scoreBreakdown = const Value.absent(),
  });
  SleepSessionsCompanion.insert({
    this.id = const Value.absent(),
    required DateTime startUtc,
    this.endUtc = const Value.absent(),
    required int localOffsetMin,
    required SessionType type,
    required int goalMinutes,
    this.score = const Value.absent(),
    this.scoreBreakdown = const Value.absent(),
  }) : startUtc = Value(startUtc),
       localOffsetMin = Value(localOffsetMin),
       type = Value(type),
       goalMinutes = Value(goalMinutes);
  static Insertable<SleepSessionRow> custom({
    Expression<int>? id,
    Expression<DateTime>? startUtc,
    Expression<DateTime>? endUtc,
    Expression<int>? localOffsetMin,
    Expression<String>? type,
    Expression<int>? goalMinutes,
    Expression<int>? score,
    Expression<String>? scoreBreakdown,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (startUtc != null) 'start_utc': startUtc,
      if (endUtc != null) 'end_utc': endUtc,
      if (localOffsetMin != null) 'local_offset_min': localOffsetMin,
      if (type != null) 'type': type,
      if (goalMinutes != null) 'goal_minutes': goalMinutes,
      if (score != null) 'score': score,
      if (scoreBreakdown != null) 'score_breakdown': scoreBreakdown,
    });
  }

  SleepSessionsCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? startUtc,
    Value<DateTime?>? endUtc,
    Value<int>? localOffsetMin,
    Value<SessionType>? type,
    Value<int>? goalMinutes,
    Value<int?>? score,
    Value<String?>? scoreBreakdown,
  }) {
    return SleepSessionsCompanion(
      id: id ?? this.id,
      startUtc: startUtc ?? this.startUtc,
      endUtc: endUtc ?? this.endUtc,
      localOffsetMin: localOffsetMin ?? this.localOffsetMin,
      type: type ?? this.type,
      goalMinutes: goalMinutes ?? this.goalMinutes,
      score: score ?? this.score,
      scoreBreakdown: scoreBreakdown ?? this.scoreBreakdown,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (startUtc.present) {
      map['start_utc'] = Variable<DateTime>(startUtc.value);
    }
    if (endUtc.present) {
      map['end_utc'] = Variable<DateTime>(endUtc.value);
    }
    if (localOffsetMin.present) {
      map['local_offset_min'] = Variable<int>(localOffsetMin.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $SleepSessionsTable.$convertertype.toSql(type.value),
      );
    }
    if (goalMinutes.present) {
      map['goal_minutes'] = Variable<int>(goalMinutes.value);
    }
    if (score.present) {
      map['score'] = Variable<int>(score.value);
    }
    if (scoreBreakdown.present) {
      map['score_breakdown'] = Variable<String>(scoreBreakdown.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SleepSessionsCompanion(')
          ..write('id: $id, ')
          ..write('startUtc: $startUtc, ')
          ..write('endUtc: $endUtc, ')
          ..write('localOffsetMin: $localOffsetMin, ')
          ..write('type: $type, ')
          ..write('goalMinutes: $goalMinutes, ')
          ..write('score: $score, ')
          ..write('scoreBreakdown: $scoreBreakdown')
          ..write(')'))
        .toString();
  }
}

class $ColonyStatesTable extends ColonyStates
    with TableInfo<$ColonyStatesTable, ColonyStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ColonyStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _vitalityMeta = const VerificationMeta(
    'vitality',
  );
  @override
  late final GeneratedColumn<double> vitality = GeneratedColumn<double>(
    'vitality',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _blessingsMeta = const VerificationMeta(
    'blessings',
  );
  @override
  late final GeneratedColumn<int> blessings = GeneratedColumn<int>(
    'blessings',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nextArrivalCostMeta = const VerificationMeta(
    'nextArrivalCost',
  );
  @override
  late final GeneratedColumn<int> nextArrivalCost = GeneratedColumn<int>(
    'next_arrival_cost',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _templeLevelMeta = const VerificationMeta(
    'templeLevel',
  );
  @override
  late final GeneratedColumn<int> templeLevel = GeneratedColumn<int>(
    'temple_level',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _devotionXpMeta = const VerificationMeta(
    'devotionXp',
  );
  @override
  late final GeneratedColumn<int> devotionXp = GeneratedColumn<int>(
    'devotion_xp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lowNightStreakMeta = const VerificationMeta(
    'lowNightStreak',
  );
  @override
  late final GeneratedColumn<int> lowNightStreak = GeneratedColumn<int>(
    'low_night_streak',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vitality,
    blessings,
    nextArrivalCost,
    templeLevel,
    devotionXp,
    lowNightStreak,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'colony_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<ColonyStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('vitality')) {
      context.handle(
        _vitalityMeta,
        vitality.isAcceptableOrUnknown(data['vitality']!, _vitalityMeta),
      );
    } else if (isInserting) {
      context.missing(_vitalityMeta);
    }
    if (data.containsKey('blessings')) {
      context.handle(
        _blessingsMeta,
        blessings.isAcceptableOrUnknown(data['blessings']!, _blessingsMeta),
      );
    } else if (isInserting) {
      context.missing(_blessingsMeta);
    }
    if (data.containsKey('next_arrival_cost')) {
      context.handle(
        _nextArrivalCostMeta,
        nextArrivalCost.isAcceptableOrUnknown(
          data['next_arrival_cost']!,
          _nextArrivalCostMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nextArrivalCostMeta);
    }
    if (data.containsKey('temple_level')) {
      context.handle(
        _templeLevelMeta,
        templeLevel.isAcceptableOrUnknown(
          data['temple_level']!,
          _templeLevelMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_templeLevelMeta);
    }
    if (data.containsKey('devotion_xp')) {
      context.handle(
        _devotionXpMeta,
        devotionXp.isAcceptableOrUnknown(data['devotion_xp']!, _devotionXpMeta),
      );
    } else if (isInserting) {
      context.missing(_devotionXpMeta);
    }
    if (data.containsKey('low_night_streak')) {
      context.handle(
        _lowNightStreakMeta,
        lowNightStreak.isAcceptableOrUnknown(
          data['low_night_streak']!,
          _lowNightStreakMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lowNightStreakMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ColonyStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ColonyStateRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      vitality: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}vitality'],
      )!,
      blessings: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}blessings'],
      )!,
      nextArrivalCost: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_arrival_cost'],
      )!,
      templeLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}temple_level'],
      )!,
      devotionXp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}devotion_xp'],
      )!,
      lowNightStreak: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}low_night_streak'],
      )!,
    );
  }

  @override
  $ColonyStatesTable createAlias(String alias) {
    return $ColonyStatesTable(attachedDatabase, alias);
  }
}

class ColonyStateRow extends DataClass implements Insertable<ColonyStateRow> {
  final int id;
  final double vitality;
  final int blessings;
  final int nextArrivalCost;
  final int templeLevel;
  final int devotionXp;
  final int lowNightStreak;
  const ColonyStateRow({
    required this.id,
    required this.vitality,
    required this.blessings,
    required this.nextArrivalCost,
    required this.templeLevel,
    required this.devotionXp,
    required this.lowNightStreak,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['vitality'] = Variable<double>(vitality);
    map['blessings'] = Variable<int>(blessings);
    map['next_arrival_cost'] = Variable<int>(nextArrivalCost);
    map['temple_level'] = Variable<int>(templeLevel);
    map['devotion_xp'] = Variable<int>(devotionXp);
    map['low_night_streak'] = Variable<int>(lowNightStreak);
    return map;
  }

  ColonyStatesCompanion toCompanion(bool nullToAbsent) {
    return ColonyStatesCompanion(
      id: Value(id),
      vitality: Value(vitality),
      blessings: Value(blessings),
      nextArrivalCost: Value(nextArrivalCost),
      templeLevel: Value(templeLevel),
      devotionXp: Value(devotionXp),
      lowNightStreak: Value(lowNightStreak),
    );
  }

  factory ColonyStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ColonyStateRow(
      id: serializer.fromJson<int>(json['id']),
      vitality: serializer.fromJson<double>(json['vitality']),
      blessings: serializer.fromJson<int>(json['blessings']),
      nextArrivalCost: serializer.fromJson<int>(json['nextArrivalCost']),
      templeLevel: serializer.fromJson<int>(json['templeLevel']),
      devotionXp: serializer.fromJson<int>(json['devotionXp']),
      lowNightStreak: serializer.fromJson<int>(json['lowNightStreak']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'vitality': serializer.toJson<double>(vitality),
      'blessings': serializer.toJson<int>(blessings),
      'nextArrivalCost': serializer.toJson<int>(nextArrivalCost),
      'templeLevel': serializer.toJson<int>(templeLevel),
      'devotionXp': serializer.toJson<int>(devotionXp),
      'lowNightStreak': serializer.toJson<int>(lowNightStreak),
    };
  }

  ColonyStateRow copyWith({
    int? id,
    double? vitality,
    int? blessings,
    int? nextArrivalCost,
    int? templeLevel,
    int? devotionXp,
    int? lowNightStreak,
  }) => ColonyStateRow(
    id: id ?? this.id,
    vitality: vitality ?? this.vitality,
    blessings: blessings ?? this.blessings,
    nextArrivalCost: nextArrivalCost ?? this.nextArrivalCost,
    templeLevel: templeLevel ?? this.templeLevel,
    devotionXp: devotionXp ?? this.devotionXp,
    lowNightStreak: lowNightStreak ?? this.lowNightStreak,
  );
  ColonyStateRow copyWithCompanion(ColonyStatesCompanion data) {
    return ColonyStateRow(
      id: data.id.present ? data.id.value : this.id,
      vitality: data.vitality.present ? data.vitality.value : this.vitality,
      blessings: data.blessings.present ? data.blessings.value : this.blessings,
      nextArrivalCost: data.nextArrivalCost.present
          ? data.nextArrivalCost.value
          : this.nextArrivalCost,
      templeLevel: data.templeLevel.present
          ? data.templeLevel.value
          : this.templeLevel,
      devotionXp: data.devotionXp.present
          ? data.devotionXp.value
          : this.devotionXp,
      lowNightStreak: data.lowNightStreak.present
          ? data.lowNightStreak.value
          : this.lowNightStreak,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ColonyStateRow(')
          ..write('id: $id, ')
          ..write('vitality: $vitality, ')
          ..write('blessings: $blessings, ')
          ..write('nextArrivalCost: $nextArrivalCost, ')
          ..write('templeLevel: $templeLevel, ')
          ..write('devotionXp: $devotionXp, ')
          ..write('lowNightStreak: $lowNightStreak')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    vitality,
    blessings,
    nextArrivalCost,
    templeLevel,
    devotionXp,
    lowNightStreak,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ColonyStateRow &&
          other.id == this.id &&
          other.vitality == this.vitality &&
          other.blessings == this.blessings &&
          other.nextArrivalCost == this.nextArrivalCost &&
          other.templeLevel == this.templeLevel &&
          other.devotionXp == this.devotionXp &&
          other.lowNightStreak == this.lowNightStreak);
}

class ColonyStatesCompanion extends UpdateCompanion<ColonyStateRow> {
  final Value<int> id;
  final Value<double> vitality;
  final Value<int> blessings;
  final Value<int> nextArrivalCost;
  final Value<int> templeLevel;
  final Value<int> devotionXp;
  final Value<int> lowNightStreak;
  const ColonyStatesCompanion({
    this.id = const Value.absent(),
    this.vitality = const Value.absent(),
    this.blessings = const Value.absent(),
    this.nextArrivalCost = const Value.absent(),
    this.templeLevel = const Value.absent(),
    this.devotionXp = const Value.absent(),
    this.lowNightStreak = const Value.absent(),
  });
  ColonyStatesCompanion.insert({
    this.id = const Value.absent(),
    required double vitality,
    required int blessings,
    required int nextArrivalCost,
    required int templeLevel,
    required int devotionXp,
    required int lowNightStreak,
  }) : vitality = Value(vitality),
       blessings = Value(blessings),
       nextArrivalCost = Value(nextArrivalCost),
       templeLevel = Value(templeLevel),
       devotionXp = Value(devotionXp),
       lowNightStreak = Value(lowNightStreak);
  static Insertable<ColonyStateRow> custom({
    Expression<int>? id,
    Expression<double>? vitality,
    Expression<int>? blessings,
    Expression<int>? nextArrivalCost,
    Expression<int>? templeLevel,
    Expression<int>? devotionXp,
    Expression<int>? lowNightStreak,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vitality != null) 'vitality': vitality,
      if (blessings != null) 'blessings': blessings,
      if (nextArrivalCost != null) 'next_arrival_cost': nextArrivalCost,
      if (templeLevel != null) 'temple_level': templeLevel,
      if (devotionXp != null) 'devotion_xp': devotionXp,
      if (lowNightStreak != null) 'low_night_streak': lowNightStreak,
    });
  }

  ColonyStatesCompanion copyWith({
    Value<int>? id,
    Value<double>? vitality,
    Value<int>? blessings,
    Value<int>? nextArrivalCost,
    Value<int>? templeLevel,
    Value<int>? devotionXp,
    Value<int>? lowNightStreak,
  }) {
    return ColonyStatesCompanion(
      id: id ?? this.id,
      vitality: vitality ?? this.vitality,
      blessings: blessings ?? this.blessings,
      nextArrivalCost: nextArrivalCost ?? this.nextArrivalCost,
      templeLevel: templeLevel ?? this.templeLevel,
      devotionXp: devotionXp ?? this.devotionXp,
      lowNightStreak: lowNightStreak ?? this.lowNightStreak,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (vitality.present) {
      map['vitality'] = Variable<double>(vitality.value);
    }
    if (blessings.present) {
      map['blessings'] = Variable<int>(blessings.value);
    }
    if (nextArrivalCost.present) {
      map['next_arrival_cost'] = Variable<int>(nextArrivalCost.value);
    }
    if (templeLevel.present) {
      map['temple_level'] = Variable<int>(templeLevel.value);
    }
    if (devotionXp.present) {
      map['devotion_xp'] = Variable<int>(devotionXp.value);
    }
    if (lowNightStreak.present) {
      map['low_night_streak'] = Variable<int>(lowNightStreak.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ColonyStatesCompanion(')
          ..write('id: $id, ')
          ..write('vitality: $vitality, ')
          ..write('blessings: $blessings, ')
          ..write('nextArrivalCost: $nextArrivalCost, ')
          ..write('templeLevel: $templeLevel, ')
          ..write('devotionXp: $devotionXp, ')
          ..write('lowNightStreak: $lowNightStreak')
          ..write(')'))
        .toString();
  }
}

class $CreaturesTable extends Creatures
    with TableInfo<$CreaturesTable, CreatureRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CreaturesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Species, String> species =
      GeneratedColumn<String>(
        'species',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Species>($CreaturesTable.$converterspecies);
  static const VerificationMeta _arrivedAtUtcMeta = const VerificationMeta(
    'arrivedAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> arrivedAtUtc = GeneratedColumn<DateTime>(
    'arrived_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<CreatureStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CreatureStatus>($CreaturesTable.$converterstatus);
  @override
  List<GeneratedColumn> get $columns => [id, species, arrivedAtUtc, status];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'creatures';
  @override
  VerificationContext validateIntegrity(
    Insertable<CreatureRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('arrived_at_utc')) {
      context.handle(
        _arrivedAtUtcMeta,
        arrivedAtUtc.isAcceptableOrUnknown(
          data['arrived_at_utc']!,
          _arrivedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_arrivedAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CreatureRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CreatureRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      species: $CreaturesTable.$converterspecies.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}species'],
        )!,
      ),
      arrivedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}arrived_at_utc'],
      )!,
      status: $CreaturesTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
    );
  }

  @override
  $CreaturesTable createAlias(String alias) {
    return $CreaturesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<Species, String, String> $converterspecies =
      const EnumNameConverter<Species>(Species.values);
  static JsonTypeConverter2<CreatureStatus, String, String> $converterstatus =
      const EnumNameConverter<CreatureStatus>(CreatureStatus.values);
}

class CreatureRow extends DataClass implements Insertable<CreatureRow> {
  final int id;
  final Species species;
  final DateTime arrivedAtUtc;
  final CreatureStatus status;
  const CreatureRow({
    required this.id,
    required this.species,
    required this.arrivedAtUtc,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    {
      map['species'] = Variable<String>(
        $CreaturesTable.$converterspecies.toSql(species),
      );
    }
    map['arrived_at_utc'] = Variable<DateTime>(arrivedAtUtc);
    {
      map['status'] = Variable<String>(
        $CreaturesTable.$converterstatus.toSql(status),
      );
    }
    return map;
  }

  CreaturesCompanion toCompanion(bool nullToAbsent) {
    return CreaturesCompanion(
      id: Value(id),
      species: Value(species),
      arrivedAtUtc: Value(arrivedAtUtc),
      status: Value(status),
    );
  }

  factory CreatureRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CreatureRow(
      id: serializer.fromJson<int>(json['id']),
      species: $CreaturesTable.$converterspecies.fromJson(
        serializer.fromJson<String>(json['species']),
      ),
      arrivedAtUtc: serializer.fromJson<DateTime>(json['arrivedAtUtc']),
      status: $CreaturesTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'species': serializer.toJson<String>(
        $CreaturesTable.$converterspecies.toJson(species),
      ),
      'arrivedAtUtc': serializer.toJson<DateTime>(arrivedAtUtc),
      'status': serializer.toJson<String>(
        $CreaturesTable.$converterstatus.toJson(status),
      ),
    };
  }

  CreatureRow copyWith({
    int? id,
    Species? species,
    DateTime? arrivedAtUtc,
    CreatureStatus? status,
  }) => CreatureRow(
    id: id ?? this.id,
    species: species ?? this.species,
    arrivedAtUtc: arrivedAtUtc ?? this.arrivedAtUtc,
    status: status ?? this.status,
  );
  CreatureRow copyWithCompanion(CreaturesCompanion data) {
    return CreatureRow(
      id: data.id.present ? data.id.value : this.id,
      species: data.species.present ? data.species.value : this.species,
      arrivedAtUtc: data.arrivedAtUtc.present
          ? data.arrivedAtUtc.value
          : this.arrivedAtUtc,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CreatureRow(')
          ..write('id: $id, ')
          ..write('species: $species, ')
          ..write('arrivedAtUtc: $arrivedAtUtc, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, species, arrivedAtUtc, status);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CreatureRow &&
          other.id == this.id &&
          other.species == this.species &&
          other.arrivedAtUtc == this.arrivedAtUtc &&
          other.status == this.status);
}

class CreaturesCompanion extends UpdateCompanion<CreatureRow> {
  final Value<int> id;
  final Value<Species> species;
  final Value<DateTime> arrivedAtUtc;
  final Value<CreatureStatus> status;
  const CreaturesCompanion({
    this.id = const Value.absent(),
    this.species = const Value.absent(),
    this.arrivedAtUtc = const Value.absent(),
    this.status = const Value.absent(),
  });
  CreaturesCompanion.insert({
    this.id = const Value.absent(),
    required Species species,
    required DateTime arrivedAtUtc,
    required CreatureStatus status,
  }) : species = Value(species),
       arrivedAtUtc = Value(arrivedAtUtc),
       status = Value(status);
  static Insertable<CreatureRow> custom({
    Expression<int>? id,
    Expression<String>? species,
    Expression<DateTime>? arrivedAtUtc,
    Expression<String>? status,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (species != null) 'species': species,
      if (arrivedAtUtc != null) 'arrived_at_utc': arrivedAtUtc,
      if (status != null) 'status': status,
    });
  }

  CreaturesCompanion copyWith({
    Value<int>? id,
    Value<Species>? species,
    Value<DateTime>? arrivedAtUtc,
    Value<CreatureStatus>? status,
  }) {
    return CreaturesCompanion(
      id: id ?? this.id,
      species: species ?? this.species,
      arrivedAtUtc: arrivedAtUtc ?? this.arrivedAtUtc,
      status: status ?? this.status,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (species.present) {
      map['species'] = Variable<String>(
        $CreaturesTable.$converterspecies.toSql(species.value),
      );
    }
    if (arrivedAtUtc.present) {
      map['arrived_at_utc'] = Variable<DateTime>(arrivedAtUtc.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $CreaturesTable.$converterstatus.toSql(status.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CreaturesCompanion(')
          ..write('id: $id, ')
          ..write('species: $species, ')
          ..write('arrivedAtUtc: $arrivedAtUtc, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }
}

class $SettingsKvTable extends SettingsKv
    with TableInfo<$SettingsKvTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsKvTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings_kv';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsKvTable createAlias(String alias) {
    return $SettingsKvTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String key;
  final String value;
  const SettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsKvCompanion toCompanion(bool nullToAbsent) {
    return SettingsKvCompanion(key: Value(key), value: Value(value));
  }

  factory SettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingRow copyWith({String? key, String? value}) =>
      SettingRow(key: key ?? this.key, value: value ?? this.value);
  SettingRow copyWithCompanion(SettingsKvCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingsKvCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsKvCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsKvCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsKvCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsKvCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsKvCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SleepSessionsTable sleepSessions = $SleepSessionsTable(this);
  late final $ColonyStatesTable colonyStates = $ColonyStatesTable(this);
  late final $CreaturesTable creatures = $CreaturesTable(this);
  late final $SettingsKvTable settingsKv = $SettingsKvTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    sleepSessions,
    colonyStates,
    creatures,
    settingsKv,
  ];
}

typedef $$SleepSessionsTableCreateCompanionBuilder =
    SleepSessionsCompanion Function({
      Value<int> id,
      required DateTime startUtc,
      Value<DateTime?> endUtc,
      required int localOffsetMin,
      required SessionType type,
      required int goalMinutes,
      Value<int?> score,
      Value<String?> scoreBreakdown,
    });
typedef $$SleepSessionsTableUpdateCompanionBuilder =
    SleepSessionsCompanion Function({
      Value<int> id,
      Value<DateTime> startUtc,
      Value<DateTime?> endUtc,
      Value<int> localOffsetMin,
      Value<SessionType> type,
      Value<int> goalMinutes,
      Value<int?> score,
      Value<String?> scoreBreakdown,
    });

class $$SleepSessionsTableFilterComposer
    extends Composer<_$AppDatabase, $SleepSessionsTable> {
  $$SleepSessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startUtc => $composableBuilder(
    column: $table.startUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endUtc => $composableBuilder(
    column: $table.endUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localOffsetMin => $composableBuilder(
    column: $table.localOffsetMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SessionType, SessionType, String> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get goalMinutes => $composableBuilder(
    column: $table.goalMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scoreBreakdown => $composableBuilder(
    column: $table.scoreBreakdown,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SleepSessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $SleepSessionsTable> {
  $$SleepSessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startUtc => $composableBuilder(
    column: $table.startUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endUtc => $composableBuilder(
    column: $table.endUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localOffsetMin => $composableBuilder(
    column: $table.localOffsetMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get goalMinutes => $composableBuilder(
    column: $table.goalMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scoreBreakdown => $composableBuilder(
    column: $table.scoreBreakdown,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SleepSessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SleepSessionsTable> {
  $$SleepSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get startUtc =>
      $composableBuilder(column: $table.startUtc, builder: (column) => column);

  GeneratedColumn<DateTime> get endUtc =>
      $composableBuilder(column: $table.endUtc, builder: (column) => column);

  GeneratedColumn<int> get localOffsetMin => $composableBuilder(
    column: $table.localOffsetMin,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<SessionType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get goalMinutes => $composableBuilder(
    column: $table.goalMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get score =>
      $composableBuilder(column: $table.score, builder: (column) => column);

  GeneratedColumn<String> get scoreBreakdown => $composableBuilder(
    column: $table.scoreBreakdown,
    builder: (column) => column,
  );
}

class $$SleepSessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SleepSessionsTable,
          SleepSessionRow,
          $$SleepSessionsTableFilterComposer,
          $$SleepSessionsTableOrderingComposer,
          $$SleepSessionsTableAnnotationComposer,
          $$SleepSessionsTableCreateCompanionBuilder,
          $$SleepSessionsTableUpdateCompanionBuilder,
          (
            SleepSessionRow,
            BaseReferences<_$AppDatabase, $SleepSessionsTable, SleepSessionRow>,
          ),
          SleepSessionRow,
          PrefetchHooks Function()
        > {
  $$SleepSessionsTableTableManager(_$AppDatabase db, $SleepSessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SleepSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SleepSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SleepSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> startUtc = const Value.absent(),
                Value<DateTime?> endUtc = const Value.absent(),
                Value<int> localOffsetMin = const Value.absent(),
                Value<SessionType> type = const Value.absent(),
                Value<int> goalMinutes = const Value.absent(),
                Value<int?> score = const Value.absent(),
                Value<String?> scoreBreakdown = const Value.absent(),
              }) => SleepSessionsCompanion(
                id: id,
                startUtc: startUtc,
                endUtc: endUtc,
                localOffsetMin: localOffsetMin,
                type: type,
                goalMinutes: goalMinutes,
                score: score,
                scoreBreakdown: scoreBreakdown,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime startUtc,
                Value<DateTime?> endUtc = const Value.absent(),
                required int localOffsetMin,
                required SessionType type,
                required int goalMinutes,
                Value<int?> score = const Value.absent(),
                Value<String?> scoreBreakdown = const Value.absent(),
              }) => SleepSessionsCompanion.insert(
                id: id,
                startUtc: startUtc,
                endUtc: endUtc,
                localOffsetMin: localOffsetMin,
                type: type,
                goalMinutes: goalMinutes,
                score: score,
                scoreBreakdown: scoreBreakdown,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SleepSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SleepSessionsTable,
      SleepSessionRow,
      $$SleepSessionsTableFilterComposer,
      $$SleepSessionsTableOrderingComposer,
      $$SleepSessionsTableAnnotationComposer,
      $$SleepSessionsTableCreateCompanionBuilder,
      $$SleepSessionsTableUpdateCompanionBuilder,
      (
        SleepSessionRow,
        BaseReferences<_$AppDatabase, $SleepSessionsTable, SleepSessionRow>,
      ),
      SleepSessionRow,
      PrefetchHooks Function()
    >;
typedef $$ColonyStatesTableCreateCompanionBuilder =
    ColonyStatesCompanion Function({
      Value<int> id,
      required double vitality,
      required int blessings,
      required int nextArrivalCost,
      required int templeLevel,
      required int devotionXp,
      required int lowNightStreak,
    });
typedef $$ColonyStatesTableUpdateCompanionBuilder =
    ColonyStatesCompanion Function({
      Value<int> id,
      Value<double> vitality,
      Value<int> blessings,
      Value<int> nextArrivalCost,
      Value<int> templeLevel,
      Value<int> devotionXp,
      Value<int> lowNightStreak,
    });

class $$ColonyStatesTableFilterComposer
    extends Composer<_$AppDatabase, $ColonyStatesTable> {
  $$ColonyStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get vitality => $composableBuilder(
    column: $table.vitality,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get blessings => $composableBuilder(
    column: $table.blessings,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nextArrivalCost => $composableBuilder(
    column: $table.nextArrivalCost,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get templeLevel => $composableBuilder(
    column: $table.templeLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get devotionXp => $composableBuilder(
    column: $table.devotionXp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lowNightStreak => $composableBuilder(
    column: $table.lowNightStreak,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ColonyStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $ColonyStatesTable> {
  $$ColonyStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get vitality => $composableBuilder(
    column: $table.vitality,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get blessings => $composableBuilder(
    column: $table.blessings,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nextArrivalCost => $composableBuilder(
    column: $table.nextArrivalCost,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get templeLevel => $composableBuilder(
    column: $table.templeLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get devotionXp => $composableBuilder(
    column: $table.devotionXp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lowNightStreak => $composableBuilder(
    column: $table.lowNightStreak,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ColonyStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ColonyStatesTable> {
  $$ColonyStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<double> get vitality =>
      $composableBuilder(column: $table.vitality, builder: (column) => column);

  GeneratedColumn<int> get blessings =>
      $composableBuilder(column: $table.blessings, builder: (column) => column);

  GeneratedColumn<int> get nextArrivalCost => $composableBuilder(
    column: $table.nextArrivalCost,
    builder: (column) => column,
  );

  GeneratedColumn<int> get templeLevel => $composableBuilder(
    column: $table.templeLevel,
    builder: (column) => column,
  );

  GeneratedColumn<int> get devotionXp => $composableBuilder(
    column: $table.devotionXp,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lowNightStreak => $composableBuilder(
    column: $table.lowNightStreak,
    builder: (column) => column,
  );
}

class $$ColonyStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ColonyStatesTable,
          ColonyStateRow,
          $$ColonyStatesTableFilterComposer,
          $$ColonyStatesTableOrderingComposer,
          $$ColonyStatesTableAnnotationComposer,
          $$ColonyStatesTableCreateCompanionBuilder,
          $$ColonyStatesTableUpdateCompanionBuilder,
          (
            ColonyStateRow,
            BaseReferences<_$AppDatabase, $ColonyStatesTable, ColonyStateRow>,
          ),
          ColonyStateRow,
          PrefetchHooks Function()
        > {
  $$ColonyStatesTableTableManager(_$AppDatabase db, $ColonyStatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ColonyStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ColonyStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ColonyStatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<double> vitality = const Value.absent(),
                Value<int> blessings = const Value.absent(),
                Value<int> nextArrivalCost = const Value.absent(),
                Value<int> templeLevel = const Value.absent(),
                Value<int> devotionXp = const Value.absent(),
                Value<int> lowNightStreak = const Value.absent(),
              }) => ColonyStatesCompanion(
                id: id,
                vitality: vitality,
                blessings: blessings,
                nextArrivalCost: nextArrivalCost,
                templeLevel: templeLevel,
                devotionXp: devotionXp,
                lowNightStreak: lowNightStreak,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required double vitality,
                required int blessings,
                required int nextArrivalCost,
                required int templeLevel,
                required int devotionXp,
                required int lowNightStreak,
              }) => ColonyStatesCompanion.insert(
                id: id,
                vitality: vitality,
                blessings: blessings,
                nextArrivalCost: nextArrivalCost,
                templeLevel: templeLevel,
                devotionXp: devotionXp,
                lowNightStreak: lowNightStreak,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ColonyStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ColonyStatesTable,
      ColonyStateRow,
      $$ColonyStatesTableFilterComposer,
      $$ColonyStatesTableOrderingComposer,
      $$ColonyStatesTableAnnotationComposer,
      $$ColonyStatesTableCreateCompanionBuilder,
      $$ColonyStatesTableUpdateCompanionBuilder,
      (
        ColonyStateRow,
        BaseReferences<_$AppDatabase, $ColonyStatesTable, ColonyStateRow>,
      ),
      ColonyStateRow,
      PrefetchHooks Function()
    >;
typedef $$CreaturesTableCreateCompanionBuilder =
    CreaturesCompanion Function({
      Value<int> id,
      required Species species,
      required DateTime arrivedAtUtc,
      required CreatureStatus status,
    });
typedef $$CreaturesTableUpdateCompanionBuilder =
    CreaturesCompanion Function({
      Value<int> id,
      Value<Species> species,
      Value<DateTime> arrivedAtUtc,
      Value<CreatureStatus> status,
    });

class $$CreaturesTableFilterComposer
    extends Composer<_$AppDatabase, $CreaturesTable> {
  $$CreaturesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Species, Species, String> get species =>
      $composableBuilder(
        column: $table.species,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<DateTime> get arrivedAtUtc => $composableBuilder(
    column: $table.arrivedAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CreatureStatus, CreatureStatus, String>
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );
}

class $$CreaturesTableOrderingComposer
    extends Composer<_$AppDatabase, $CreaturesTable> {
  $$CreaturesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get species => $composableBuilder(
    column: $table.species,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get arrivedAtUtc => $composableBuilder(
    column: $table.arrivedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CreaturesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CreaturesTable> {
  $$CreaturesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Species, String> get species =>
      $composableBuilder(column: $table.species, builder: (column) => column);

  GeneratedColumn<DateTime> get arrivedAtUtc => $composableBuilder(
    column: $table.arrivedAtUtc,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<CreatureStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);
}

class $$CreaturesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CreaturesTable,
          CreatureRow,
          $$CreaturesTableFilterComposer,
          $$CreaturesTableOrderingComposer,
          $$CreaturesTableAnnotationComposer,
          $$CreaturesTableCreateCompanionBuilder,
          $$CreaturesTableUpdateCompanionBuilder,
          (
            CreatureRow,
            BaseReferences<_$AppDatabase, $CreaturesTable, CreatureRow>,
          ),
          CreatureRow,
          PrefetchHooks Function()
        > {
  $$CreaturesTableTableManager(_$AppDatabase db, $CreaturesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CreaturesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CreaturesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CreaturesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<Species> species = const Value.absent(),
                Value<DateTime> arrivedAtUtc = const Value.absent(),
                Value<CreatureStatus> status = const Value.absent(),
              }) => CreaturesCompanion(
                id: id,
                species: species,
                arrivedAtUtc: arrivedAtUtc,
                status: status,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required Species species,
                required DateTime arrivedAtUtc,
                required CreatureStatus status,
              }) => CreaturesCompanion.insert(
                id: id,
                species: species,
                arrivedAtUtc: arrivedAtUtc,
                status: status,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CreaturesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CreaturesTable,
      CreatureRow,
      $$CreaturesTableFilterComposer,
      $$CreaturesTableOrderingComposer,
      $$CreaturesTableAnnotationComposer,
      $$CreaturesTableCreateCompanionBuilder,
      $$CreaturesTableUpdateCompanionBuilder,
      (
        CreatureRow,
        BaseReferences<_$AppDatabase, $CreaturesTable, CreatureRow>,
      ),
      CreatureRow,
      PrefetchHooks Function()
    >;
typedef $$SettingsKvTableCreateCompanionBuilder =
    SettingsKvCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$SettingsKvTableUpdateCompanionBuilder =
    SettingsKvCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$SettingsKvTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsKvTable> {
  $$SettingsKvTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsKvTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsKvTable> {
  $$SettingsKvTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsKvTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsKvTable> {
  $$SettingsKvTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsKvTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsKvTable,
          SettingRow,
          $$SettingsKvTableFilterComposer,
          $$SettingsKvTableOrderingComposer,
          $$SettingsKvTableAnnotationComposer,
          $$SettingsKvTableCreateCompanionBuilder,
          $$SettingsKvTableUpdateCompanionBuilder,
          (
            SettingRow,
            BaseReferences<_$AppDatabase, $SettingsKvTable, SettingRow>,
          ),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$SettingsKvTableTableManager(_$AppDatabase db, $SettingsKvTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsKvTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsKvTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsKvTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SettingsKvCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => SettingsKvCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsKvTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsKvTable,
      SettingRow,
      $$SettingsKvTableFilterComposer,
      $$SettingsKvTableOrderingComposer,
      $$SettingsKvTableAnnotationComposer,
      $$SettingsKvTableCreateCompanionBuilder,
      $$SettingsKvTableUpdateCompanionBuilder,
      (SettingRow, BaseReferences<_$AppDatabase, $SettingsKvTable, SettingRow>),
      SettingRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SleepSessionsTableTableManager get sleepSessions =>
      $$SleepSessionsTableTableManager(_db, _db.sleepSessions);
  $$ColonyStatesTableTableManager get colonyStates =>
      $$ColonyStatesTableTableManager(_db, _db.colonyStates);
  $$CreaturesTableTableManager get creatures =>
      $$CreaturesTableTableManager(_db, _db.creatures);
  $$SettingsKvTableTableManager get settingsKv =>
      $$SettingsKvTableTableManager(_db, _db.settingsKv);
}
