import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../domain/entities/creature.dart';
import '../domain/entities/sleep_session.dart';

part 'database.g.dart';

@DataClassName('SleepSessionRow')
class SleepSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get startUtc => dateTime()();
  DateTimeColumn get endUtc => dateTime().nullable()();
  IntColumn get localOffsetMin => integer()();
  TextColumn get type => textEnum<SessionType>()();
  IntColumn get goalMinutes => integer()();
  IntColumn get score => integer().nullable()();
  TextColumn get scoreBreakdown => text().nullable()(); // ScoreBreakdown JSON
}

@DataClassName('ColonyStateRow')
class ColonyStates extends Table {
  IntColumn get id => integer()(); // always 1 — singleton row
  RealColumn get vitality => real()();
  IntColumn get blessings => integer()();
  IntColumn get nextArrivalCost => integer()();
  IntColumn get templeLevel => integer()();
  IntColumn get devotionXp => integer()();
  IntColumn get lowNightStreak => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CreatureRow')
class Creatures extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get species => textEnum<Species>()();
  DateTimeColumn get arrivedAtUtc => dateTime()();
  TextColumn get status => textEnum<CreatureStatus>()();
}

@DataClassName('SettingRow')
class SettingsKv extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [SleepSessions, ColonyStates, Creatures, SettingsKv])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'slumber_cult'));
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;
}
