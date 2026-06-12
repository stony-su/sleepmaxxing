import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/data/database.dart';
import 'package:slumber_cult/data/repositories/colony_repository.dart';
import 'package:slumber_cult/data/repositories/session_repository.dart';
import 'package:slumber_cult/data/repositories/settings_repository.dart';
import 'package:slumber_cult/domain/entities/colony_state.dart';
import 'package:slumber_cult/domain/entities/creature.dart';
import 'package:slumber_cult/domain/entities/score_breakdown.dart';
import 'package:slumber_cult/domain/entities/sleep_session.dart';

import '../helpers/test_db.dart';

void main() {
  late AppDatabase db;
  late SessionRepository sessions;
  late ColonyRepository colony;
  late SettingsRepository settings;

  setUp(() {
    db = openTestDb();
    sessions = SessionRepository(db);
    colony = ColonyRepository(db);
    settings = SettingsRepository(db);
  });
  tearDown(() => db.close());

  // Inserts a completed, scored night starting at [startUtc] (UTC+0 offset).
  Future<void> scoredNight(DateTime startUtc, {int score = 80}) =>
      sessions.insertCompleted(SleepSession(
        startUtc: startUtc,
        endUtc: startUtc.add(const Duration(hours: 8)),
        localOffsetMin: 0,
        type: SessionType.night,
        goalMinutes: 480,
        score: score,
        breakdown:
            const ScoreBreakdown(durationPoints: 60, consistencyPoints: 20),
      ));

  group('SessionRepository', () {
    test('start, find open, complete, then no open session', () async {
      final id = await sessions.startSession(
          startUtc: DateTime.utc(2026, 6, 10, 22),
          localOffsetMin: 0,
          type: SessionType.night,
          goalMinutes: 480);
      final open = (await sessions.openSession())!;
      expect(open.id, id);
      expect(open.startUtc.isUtc, isTrue); // repository normalizes to UTC

      await sessions.completeSession(id,
          endUtc: DateTime.utc(2026, 6, 11, 6),
          score: 95,
          breakdown:
              const ScoreBreakdown(durationPoints: 60, consistencyPoints: 35));
      expect(await sessions.openSession(), isNull);

      final all = await sessions.allCompleted();
      expect(all.single.score, 95);
      expect(all.single.breakdown!.consistencyPoints, 35);
    });

    test('discardSession deletes the row', () async {
      final id = await sessions.startSession(
          startUtc: DateTime.utc(2026, 6, 10, 22),
          localOffsetMin: 0,
          type: SessionType.night,
          goalMinutes: 480);
      await sessions.discardSession(id);
      expect(await sessions.openSession(), isNull);
      expect(await sessions.allCompleted(), isEmpty);
    });

    test('recentNightBedtimes: scored nights only, most recent first', () async {
      await scoredNight(DateTime.utc(2026, 6, 8, 22, 0)); // bed 22:00
      await scoredNight(DateTime.utc(2026, 6, 9, 23, 0)); // bed 23:00
      // A nap and an unscored night must be excluded.
      await sessions.insertCompleted(SleepSession(
          startUtc: DateTime.utc(2026, 6, 9, 13),
          endUtc: DateTime.utc(2026, 6, 9, 14),
          localOffsetMin: 0,
          type: SessionType.nap,
          goalMinutes: 480));
      await sessions.insertCompleted(SleepSession(
          startUtc: DateTime.utc(2026, 6, 7, 21),
          endUtc: DateTime.utc(2026, 6, 8, 5),
          localOffsetMin: 0,
          type: SessionType.night,
          goalMinutes: 480)); // no score
      final bedtimes = await sessions.recentNightBedtimes();
      expect(bedtimes, [23 * 60, 22 * 60]);
    });

    test('hasScoredNightEndingOn matches the experienced wake date', () async {
      await scoredNight(DateTime.utc(2026, 6, 9, 22)); // wakes Jun 10 06:00
      expect(await sessions.hasScoredNightEndingOn(DateTime(2026, 6, 10)),
          isTrue);
      expect(await sessions.hasScoredNightEndingOn(DateTime(2026, 6, 11)),
          isFalse);
    });
  });

  group('ColonyRepository', () {
    test('state round-trips through the singleton row', () async {
      expect(await colony.getState(), isNull);
      await colony.saveState(ColonyState.initial().copyWith(vitality: 81.5));
      final s = (await colony.getState())!;
      expect(s.vitality, 81.5);
      expect(s.nextArrivalCost, 2);
    });

    test('creatures are ordered by arrival and update status', () async {
      final late = await colony.addCreature(
          Species.mosskin, DateTime.utc(2026, 6, 5));
      final early = await colony.addCreature(
          Species.orbling, DateTime.utc(2026, 6, 1));
      final roster = await colony.getCreatures();
      expect(roster.map((c) => c.id), [early, late]);

      await colony.setCreatureStatus(late, CreatureStatus.wandered);
      final updated = await colony.getCreatures();
      expect(updated.last.status, CreatureStatus.wandered);
    });
  });

  group('SettingsRepository', () {
    test('returns documented defaults when unset', () async {
      expect(await settings.goalMinutes(), 480);
      expect(await settings.typicalBedtimeMinute(), 1380);
      expect(await settings.cultName(), 'The Drowsing');
      expect(await settings.onboardingComplete(), isFalse);
      final alarm = await settings.alarmConfig();
      expect(alarm.hour, 7);
      expect(alarm.weekdays, {1, 2, 3, 4, 5});
    });

    test('set/get round-trips, including empty alarm weekdays', () async {
      await settings.setGoalMinutes(450);
      await settings.setOnboardingComplete(true);
      await settings.setAlarmConfig(AlarmConfig.defaults
          .copyWith(weekdays: <int>{}, snoozeMinutes: 5));
      expect(await settings.goalMinutes(), 450);
      expect(await settings.onboardingComplete(), isTrue);
      final alarm = await settings.alarmConfig();
      expect(alarm.weekdays, isEmpty);
      expect(alarm.snoozeMinutes, 5);
    });
  });
}
