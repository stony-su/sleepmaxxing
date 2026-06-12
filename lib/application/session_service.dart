import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/colony_repository.dart';
import '../data/repositories/session_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../domain/colony_rules.dart';
import '../domain/entities/colony_state.dart';
import '../domain/entities/creature.dart';
import '../domain/entities/score_breakdown.dart';
import '../domain/entities/sleep_session.dart';
import '../domain/session_validation.dart';
import '../domain/sleep_score_engine.dart';
import 'providers.dart';

/// Everything the "Rite of Dawn" morning summary needs to render.
class MorningResult {
  final SleepSession session;
  final ScoreBreakdown? breakdown; // null when unscored (duplicate night)
  final double vitalityBefore;
  final double vitalityAfter;
  final List<ColonyEvent> events;
  final bool alreadyScoredTonight;

  const MorningResult({
    required this.session,
    required this.breakdown,
    required this.vitalityBefore,
    required this.vitalityAfter,
    required this.events,
    this.alreadyScoredTonight = false,
  });
}

sealed class EndSessionResult {
  const EndSessionResult();
}

/// Session was under 30 minutes — discarded, gentle copy in the UI.
class EndDiscardedFalseStart extends EndSessionResult {
  const EndDiscardedFalseStart();
}

/// Session ran past 14h — UI must ask the user to confirm a wake time,
/// then call endNight(endUtcOverride: ...).
class EndNeedsTrim extends EndSessionResult {
  final DateTime suggestedEndUtc;
  const EndNeedsTrim(this.suggestedEndUtc);
}

class EndCompleted extends EndSessionResult {
  final MorningResult result;
  const EndCompleted(this.result);
}

class SessionService {
  final SessionRepository sessions;
  final ColonyRepository colony;
  final SettingsRepository settings;
  final SleepScoreEngine engine;
  final ColonyRules rules;
  final DateTime Function() now; // injectable local-time clock

  SessionService({
    required this.sessions,
    required this.colony,
    required this.settings,
    required this.engine,
    required this.rules,
    DateTime Function()? clock,
  }) : now = clock ?? DateTime.now;

  int _offsetMinOf(DateTime local) => local.timeZoneOffset.inMinutes;

  /// Starts the night session ("The Offering").
  Future<int> beginNight() async {
    final local = now();
    return sessions.startSession(
      startUtc: local.toUtc(),
      localOffsetMin: _offsetMinOf(local),
      type: SessionType.night,
      goalMinutes: await settings.goalMinutes(),
    );
  }

  Future<SleepSession?> openSession() => sessions.openSession();

  /// Ends the open night session. [endUtcOverride] is used by the trim flow
  /// and orphan recovery when the user confirms an earlier wake time.
  Future<EndSessionResult> endNight({DateTime? endUtcOverride}) async {
    final open = await sessions.openSession();
    if (open == null) {
      throw StateError('endNight called with no open session');
    }
    final endUtc = (endUtcOverride ?? now().toUtc()).toUtc();
    final check = checkNightSession(startUtc: open.startUtc, endUtc: endUtc);
    if (check is FalseStart) {
      await sessions.discardSession(open.id!);
      return const EndDiscardedFalseStart();
    }
    if (check is OverlongSession && endUtcOverride == null) {
      return EndNeedsTrim(check.suggestedEndUtc);
    }
    return EndCompleted(await _completeAndScore(open, endUtc));
  }

  Future<MorningResult> _completeAndScore(
      SleepSession open, DateTime endUtc) async {
    final experiencedEnd = endUtc.add(Duration(minutes: open.localOffsetMin));
    final duplicate = await sessions.hasScoredNightEndingOn(experiencedEnd);
    final stateBefore = await colony.getState() ?? ColonyState.initial();

    if (duplicate) {
      // Spec §3.7: only one scored night per calendar night.
      await sessions.completeSession(open.id!, endUtc: endUtc);
      return MorningResult(
        session: SleepSession(
          id: open.id,
          startUtc: open.startUtc,
          endUtc: endUtc,
          localOffsetMin: open.localOffsetMin,
          type: open.type,
          goalMinutes: open.goalMinutes,
        ),
        breakdown: null,
        vitalityBefore: stateBefore.vitality,
        vitalityAfter: stateBefore.vitality,
        events: const [],
        alreadyScoredTonight: true,
      );
    }

    final prevBedtimes =
        await sessions.recentNightBedtimes(limit: 7, excludeId: open.id);
    final breakdown = engine.score(
      actualMinutes: endUtc.difference(open.startUtc).inMinutes,
      goalMinutes: open.goalMinutes,
      bedtimeMinuteOfDay: open.bedtimeMinuteOfDay,
      previousBedtimes: prevBedtimes,
    );

    final creatures = await colony.getCreatures();
    final outcome = rules.applyNight(
        state: stateBefore,
        creatures: creatures,
        nightScore: breakdown.total);

    await sessions.completeSession(open.id!,
        endUtc: endUtc, score: breakdown.total, breakdown: breakdown);
    await colony.saveState(outcome.state);
    for (final event in outcome.events) {
      switch (event) {
        case CreatureArrived(:final species):
          await colony.addCreature(species, endUtc);
        case CreatureReturned(:final creatureId):
          await colony.setCreatureStatus(creatureId, CreatureStatus.present);
        case CreatureWandered(:final creatureId):
          await colony.setCreatureStatus(creatureId, CreatureStatus.wandered);
        case BlessingEarned() || TempleLevelUp():
          break; // carried in state / shown via events list
      }
    }

    return MorningResult(
      session: SleepSession(
        id: open.id,
        startUtc: open.startUtc,
        endUtc: endUtc,
        localOffsetMin: open.localOffsetMin,
        type: open.type,
        goalMinutes: open.goalMinutes,
        score: breakdown.total,
        breakdown: breakdown,
      ),
      breakdown: breakdown,
      vitalityBefore: stateBefore.vitality,
      vitalityAfter: outcome.state.vitality,
      events: outcome.events,
    );
  }

  /// "Log last night" (spec §6): manual bed/wake entry, scored normally.
  Future<EndSessionResult> logLastNight({
    required DateTime bedLocal,
    required DateTime wakeLocal,
  }) async {
    if (await sessions.openSession() != null) {
      throw StateError('cannot log a night while a session is open');
    }
    final startUtc = bedLocal.toUtc();
    final endUtc = wakeLocal.toUtc();
    final check = checkNightSession(startUtc: startUtc, endUtc: endUtc);
    if (check is FalseStart) return const EndDiscardedFalseStart();
    if (check is OverlongSession) return EndNeedsTrim(check.suggestedEndUtc);
    await sessions.startSession(
      startUtc: startUtc,
      localOffsetMin: _offsetMinOf(bedLocal),
      type: SessionType.night,
      goalMinutes: await settings.goalMinutes(),
    );
    final open = (await sessions.openSession())!;
    return EndCompleted(await _completeAndScore(open, endUtc));
  }

  /// Naps are logged, never scored, never touch the colony (spec §3.7).
  Future<void> logNap({
    required DateTime startLocal,
    required DateTime endLocal,
  }) async {
    await sessions.insertCompleted(SleepSession(
      startUtc: startLocal.toUtc(),
      endUtc: endLocal.toUtc(),
      localOffsetMin: _offsetMinOf(startLocal),
      type: SessionType.nap,
      goalMinutes: await settings.goalMinutes(),
    ));
  }
}

final sessionServiceProvider = Provider((ref) => SessionService(
      sessions: ref.watch(sessionRepositoryProvider),
      colony: ref.watch(colonyRepositoryProvider),
      settings: ref.watch(settingsRepositoryProvider),
      engine: ref.watch(scoreEngineProvider),
      rules: ref.watch(colonyRulesProvider),
    ));
