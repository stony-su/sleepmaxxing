import 'circular_time.dart';
import 'entities/score_breakdown.dart';

class SleepScoreEngine {
  static const consistencyFullWindowMin = 45; // +/- minutes for full credit
  static const consistencyZeroAtMin = 180; // +/- minutes for zero credit
  static const coldStartNights = 3;
  static const rollingWindow = 7;

  const SleepScoreEngine();

  /// [previousBedtimes] are minute-of-day bedtimes of previously *scored*
  /// nights, most recent first. Only the first [rollingWindow] are used.
  ScoreBreakdown score({
    required int actualMinutes,
    required int goalMinutes,
    required int bedtimeMinuteOfDay,
    required List<int> previousBedtimes,
  }) {
    final durationRatio = (actualMinutes / goalMinutes).clamp(0.0, 1.0);

    if (previousBedtimes.length < coldStartNights) {
      return ScoreBreakdown(
        durationPoints: (durationRatio * 100).round(),
        consistencyPoints: 0,
        coldStart: true,
      );
    }

    final durationPoints = (durationRatio * 60).round();
    final avg = circularMeanMinuteOfDay(
        previousBedtimes.take(rollingWindow).toList());
    final dev = circularDistanceMinutes(bedtimeMinuteOfDay, avg);

    final int consistencyPoints;
    if (dev <= consistencyFullWindowMin) {
      consistencyPoints = 40;
    } else if (dev >= consistencyZeroAtMin) {
      consistencyPoints = 0;
    } else {
      consistencyPoints = (40 *
              (consistencyZeroAtMin - dev) /
              (consistencyZeroAtMin - consistencyFullWindowMin))
          .round();
    }

    return ScoreBreakdown(
      durationPoints: durationPoints,
      consistencyPoints: consistencyPoints,
    );
  }
}
