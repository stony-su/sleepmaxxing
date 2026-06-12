import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/data/database.dart';
import 'package:slumber_cult/domain/entities/sleep_session.dart';

import '../helpers/test_db.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = openTestDb());
  tearDown(() => db.close());

  test('sleep session rows round-trip with the instant preserved', () async {
    final start = DateTime.utc(2026, 6, 10, 14, 0);
    final id = await db.into(db.sleepSessions).insert(
        SleepSessionsCompanion.insert(
            startUtc: start,
            localOffsetMin: 540,
            type: SessionType.night,
            goalMinutes: 480));
    final row = await (db.select(db.sleepSessions)
          ..where((t) => t.id.equals(id)))
        .getSingle();
    expect(row.startUtc.toUtc(), start); // instant survives; flag may not
    expect(row.endUtc, null);
    expect(row.type, SessionType.night);
  });

  test('colony state row 1 upserts as a singleton', () async {
    await db.into(db.colonyStates).insertOnConflictUpdate(ColonyStateRow(
        id: 1,
        vitality: 70,
        blessings: 0,
        nextArrivalCost: 2,
        templeLevel: 1,
        devotionXp: 0,
        lowNightStreak: 0));
    await db.into(db.colonyStates).insertOnConflictUpdate(ColonyStateRow(
        id: 1,
        vitality: 79,
        blessings: 1,
        nextArrivalCost: 2,
        templeLevel: 1,
        devotionXp: 100,
        lowNightStreak: 0));
    final rows = await db.select(db.colonyStates).get();
    expect(rows, hasLength(1));
    expect(rows.single.vitality, 79);
  });
}
