import 'score_breakdown.dart';

enum SessionType { night, nap }

class SleepSession {
  final int? id;
  final DateTime startUtc;
  final DateTime? endUtc; // null while the session is open
  final int localOffsetMin; // UTC offset in minutes, captured at session start
  final SessionType type;
  final int goalMinutes;
  final int? score; // null for naps, open, discarded-as-duplicate sessions
  final ScoreBreakdown? breakdown;

  const SleepSession({
    this.id,
    required this.startUtc,
    this.endUtc,
    required this.localOffsetMin,
    required this.type,
    required this.goalMinutes,
    this.score,
    this.breakdown,
  });

  int? get durationMinutes => endUtc?.difference(startUtc).inMinutes;

  /// Wall-clock time the user experienced at bedtime (DST/timezone safe).
  DateTime get experiencedStart =>
      startUtc.add(Duration(minutes: localOffsetMin));

  DateTime? get experiencedEnd =>
      endUtc?.add(Duration(minutes: localOffsetMin));

  int get bedtimeMinuteOfDay =>
      experiencedStart.hour * 60 + experiencedStart.minute;

  int? get wakeMinuteOfDay {
    final e = experiencedEnd;
    return e == null ? null : e.hour * 60 + e.minute;
  }
}
