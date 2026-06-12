import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/session_service.dart';
import 'package:slumber_cult/data/database.dart';
import 'package:slumber_cult/data/repositories/colony_repository.dart';
import 'package:slumber_cult/data/repositories/session_repository.dart';
import 'package:slumber_cult/data/repositories/settings_repository.dart';
import 'package:slumber_cult/domain/colony_rules.dart';
import 'package:slumber_cult/domain/entities/colony_state.dart';
import 'package:slumber_cult/domain/entities/creature.dart';
import 'package:slumber_cult/domain/entities/sleep_session.dart';
import 'package:slumber_cult/domain/sleep_score_engine.dart';

import '../helpers/test_db.dart';

void main() {
  late AppDatabase db;
  late SessionRepository sessions;
  late ColonyRepository colony;
  late DateTime fakeNow;
  late SessionService service;

  setUp(() async {
    db = openTestDb();
    sessions = SessionRepository(db);
    colony = ColonyRepository(db);
    // Simulate a completed onboarding.
    await colony.saveState(ColonyState.initial());
    await colony.addCreature(Species.orbling, DateTime.utc(2026, 6, 1));
    fakeNow = DateTime(2026, 6, 10, 23, 0);
    service = SessionService(
      sessions: sessions,
      colony: colony,
      settings: SettingsRepository(db),
      engine: const SleepScoreEngine(),
      rules: const ColonyRules(),
      clock: () => fakeNow,
    );
  });
  tearDown(() => db.close());

  test('beginNight opens a session with the configured goal', () async {
    await service.beginNight();
    final open = (await sessions.openSession())!;
    expect(open.goalMinutes, 480); // default goal
    expect(open.endUtc, isNull);
  });

  test('ending after 10 minutes discards as a false start', () async {
    await service.beginNight();
    fakeNow = fakeNow.add(const Duration(minutes: 10));
    final result = await service.endNight();
    expect(result, isA<EndDiscardedFalseStart>());
    expect(await sessions.openSession(), isNull);
    expect(await sessions.allCompleted(), isEmpty);
    expect((await colony.getState())!.vitality, 70); // colony untouched
  });

  test('ending after 20 hours asks to trim, then completes with override',
      () async {
    await service.beginNight();
    final startUtc = (await sessions.openSession())!.startUtc;
    fakeNow = fakeNow.add(const Duration(hours: 20));
    final result = await service.endNight();
    expect(result, isA<EndNeedsTrim>());
    final suggested = (result as EndNeedsTrim).suggestedEndUtc;
    expect(suggested, startUtc.add(const Duration(hours: 14)));

    final confirmed = await service.endNight(endUtcOverride: suggested);
    expect(confirmed, isA<EndCompleted>());
  });

  test('a full night is scored, persisted, and moves the colony', () async {
    await service.beginNight();
    fakeNow = fakeNow.add(const Duration(hours: 8));
    final result = await service.endNight();
    expect(result, isA<EndCompleted>());
    final morning = (result as EndCompleted).result;

    // Cold start: first night ever, duration-only at goal -> 100.
    expect(morning.breakdown!.coldStart, isTrue);
    expect(morning.breakdown!.total, 100);
    expect(morning.vitalityBefore, 70);
    expect(morning.vitalityAfter, closeTo(79, 0.001));
    expect(morning.events.whereType<BlessingEarned>(), hasLength(1));

    final saved = await sessions.allCompleted();
    expect(saved.single.score, 100);
    expect((await colony.getState())!.blessings, 1);
  });

  test('second night ending on the same wake date completes unscored',
      () async {
    // Night one: 23:00 -> 07:00, wakes Jun 11.
    await service.beginNight();
    fakeNow = fakeNow.add(const Duration(hours: 8));
    await service.endNight();

    // Night two: starts Jun 11 08:00, ends Jun 11 16:00 — same wake date.
    fakeNow = fakeNow.add(const Duration(hours: 1));
    await service.beginNight();
    fakeNow = fakeNow.add(const Duration(hours: 8));
    final result = await service.endNight();
    final morning = (result as EndCompleted).result;
    expect(morning.alreadyScoredTonight, isTrue);
    expect(morning.breakdown, isNull);
    expect(morning.events, isEmpty);
  });

  test('logLastNight scores a manual entry through the same path', () async {
    final result = await service.logLastNight(
      bedLocal: DateTime(2026, 6, 9, 23, 0),
      wakeLocal: DateTime(2026, 6, 10, 7, 0),
    );
    expect(result, isA<EndCompleted>());
    final saved = await sessions.allCompleted();
    expect(saved.single.score, isNotNull);
    expect(await sessions.openSession(), isNull);
  });

  test('logNap stores an unscored nap and leaves the colony alone', () async {
    await service.logNap(
      startLocal: DateTime(2026, 6, 10, 14, 0),
      endLocal: DateTime(2026, 6, 10, 15, 0),
    );
    final saved = await sessions.allCompleted();
    expect(saved.single.type, SessionType.nap);
    expect(saved.single.score, isNull);
    expect((await colony.getState())!.vitality, 70);
  });
}
