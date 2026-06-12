import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/entities/score_breakdown.dart';
import '../../domain/entities/sleep_session.dart';
import '../database.dart';

class SessionRepository {
  final AppDatabase db;
  SessionRepository(this.db);

  SleepSession _map(SleepSessionRow row) => SleepSession(
        id: row.id,
        startUtc: row.startUtc.toUtc(),
        endUtc: row.endUtc?.toUtc(),
        localOffsetMin: row.localOffsetMin,
        type: row.type,
        goalMinutes: row.goalMinutes,
        score: row.score,
        breakdown: row.scoreBreakdown == null
            ? null
            : ScoreBreakdown.fromJson(
                jsonDecode(row.scoreBreakdown!) as Map<String, dynamic>),
      );

  Future<int> startSession({
    required DateTime startUtc,
    required int localOffsetMin,
    required SessionType type,
    required int goalMinutes,
  }) =>
      db.into(db.sleepSessions).insert(SleepSessionsCompanion.insert(
            startUtc: startUtc,
            localOffsetMin: localOffsetMin,
            type: type,
            goalMinutes: goalMinutes,
          ));

  /// The open (endUtc == null) session, if any. At most one exists.
  Future<SleepSession?> openSession() async {
    final row = await (db.select(db.sleepSessions)
          ..where((t) => t.endUtc.isNull()))
        .getSingleOrNull();
    return row == null ? null : _map(row);
  }

  Future<void> completeSession(
    int id, {
    required DateTime endUtc,
    int? score,
    ScoreBreakdown? breakdown,
  }) =>
      (db.update(db.sleepSessions)..where((t) => t.id.equals(id)))
          .write(SleepSessionsCompanion(
        endUtc: Value(endUtc),
        score: Value(score),
        scoreBreakdown:
            Value(breakdown == null ? null : jsonEncode(breakdown.toJson())),
      ));

  Future<void> discardSession(int id) =>
      (db.delete(db.sleepSessions)..where((t) => t.id.equals(id))).go();

  /// Inserts an already-finished session (manual logs and naps).
  Future<int> insertCompleted(SleepSession s) =>
      db.into(db.sleepSessions).insert(SleepSessionsCompanion.insert(
            startUtc: s.startUtc,
            endUtc: Value(s.endUtc),
            localOffsetMin: s.localOffsetMin,
            type: s.type,
            goalMinutes: s.goalMinutes,
            score: Value(s.score),
            scoreBreakdown: Value(s.breakdown == null
                ? null
                : jsonEncode(s.breakdown!.toJson())),
          ));

  /// Bedtimes (minute-of-day, experienced wall clock) of scored nights,
  /// most recent first. Excludes naps, unscored sessions, and [excludeId].
  Future<List<int>> recentNightBedtimes({int limit = 7, int? excludeId}) async {
    final query = db.select(db.sleepSessions)
      ..where(
          (t) => t.type.equalsValue(SessionType.night) & t.score.isNotNull())
      ..orderBy([(t) => OrderingTerm.desc(t.startUtc)])
      ..limit(limit + 1); // one spare in case excludeId is in range
    final rows = await query.get();
    return rows
        .where((r) => r.id != excludeId)
        .take(limit)
        .map((r) => _map(r).bedtimeMinuteOfDay)
        .toList();
  }

  /// All completed sessions (nights and naps), oldest first.
  Future<List<SleepSession>> allCompleted() async {
    final rows = await (db.select(db.sleepSessions)
          ..where((t) => t.endUtc.isNotNull())
          ..orderBy([(t) => OrderingTerm.asc(t.startUtc)]))
        .get();
    return rows.map(_map).toList();
  }

  Stream<List<SleepSession>> watchCompleted() => (db.select(db.sleepSessions)
        ..where((t) => t.endUtc.isNotNull())
        ..orderBy([(t) => OrderingTerm.asc(t.startUtc)]))
      .watch()
      .map((rows) => rows.map(_map).toList());

  /// True if a scored night already ended on the given experienced
  /// (wall-clock) date. Enforces "one scored night per calendar night".
  Future<bool> hasScoredNightEndingOn(DateTime experiencedDate) async {
    final rows = await (db.select(db.sleepSessions)
          ..where((t) =>
              t.type.equalsValue(SessionType.night) & t.score.isNotNull()))
        .get();
    return rows.map(_map).any((s) {
      final e = s.experiencedEnd;
      return e != null &&
          e.year == experiencedDate.year &&
          e.month == experiencedDate.month &&
          e.day == experiencedDate.day;
    });
  }
}
