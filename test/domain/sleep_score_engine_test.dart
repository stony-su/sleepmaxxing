import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/sleep_score_engine.dart';

void main() {
  const engine = SleepScoreEngine();
  // Stable history: bedtime 23:00 every night.
  final steady = List<int>.filled(7, 1380);

  group('duration component', () {
    test('at goal earns full 60', () {
      final b = engine.score(
          actualMinutes: 480,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380,
          previousBedtimes: steady);
      expect(b.durationPoints, 60);
    });

    test('half of goal earns 30', () {
      final b = engine.score(
          actualMinutes: 240,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380,
          previousBedtimes: steady);
      expect(b.durationPoints, 30);
    });

    test('oversleep is capped at 60 (no penalty)', () {
      final b = engine.score(
          actualMinutes: 700,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380,
          previousBedtimes: steady);
      expect(b.durationPoints, 60);
    });

    test('zero sleep earns 0 duration points', () {
      final b = engine.score(
          actualMinutes: 0,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380,
          previousBedtimes: steady);
      expect(b.durationPoints, 0);
    });
  });

  group('consistency component', () {
    test('within +/-45 min earns full 40', () {
      final b = engine.score(
          actualMinutes: 480,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380 + 45,
          previousBedtimes: steady);
      expect(b.consistencyPoints, 40);
      expect(b.total, 100);
    });

    test('90 min off earns 27 (linear between 45 and 180)', () {
      // 40 * (180 - 90) / (180 - 45) = 26.67 -> rounds to 27
      final b = engine.score(
          actualMinutes: 480,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380 - 90,
          previousBedtimes: steady);
      expect(b.consistencyPoints, 27);
    });

    test('3h or more off earns 0', () {
      final b = engine.score(
          actualMinutes: 480,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380 - 180,
          previousBedtimes: steady);
      expect(b.consistencyPoints, 0);
      expect(b.total, 60);
    });

    test('history straddling midnight is judged on the circle', () {
      // History alternates 23:30 / 00:30 -> circular mean ~00:00.
      // Tonight at 00:00 is within the full-credit window -> full 40.
      final b = engine.score(
          actualMinutes: 480,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 0,
          previousBedtimes: [1410, 30, 1410, 30, 1410, 30, 1410]);
      expect(b.consistencyPoints, 40);
    });

    test('only the 7 most recent previous bedtimes are used', () {
      // First 7 entries are 23:00; an 8th wildly different entry must be ignored.
      final history = [...List<int>.filled(7, 1380), 720];
      final b = engine.score(
          actualMinutes: 480,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380,
          previousBedtimes: history);
      expect(b.consistencyPoints, 40);
    });
  });

  group('cold start (< 3 previous scored nights)', () {
    test('duration-only scaled to 100, flagged coldStart', () {
      final b = engine.score(
          actualMinutes: 360,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380,
          previousBedtimes: [1380, 1390]); // only 2 prior nights
      expect(b.coldStart, isTrue);
      expect(b.durationPoints, 75); // 360/480 * 100
      expect(b.consistencyPoints, 0);
      expect(b.total, 75);
    });

    test('3 previous nights is no longer cold start', () {
      final b = engine.score(
          actualMinutes: 480,
          goalMinutes: 480,
          bedtimeMinuteOfDay: 1380,
          previousBedtimes: [1380, 1380, 1380]);
      expect(b.coldStart, isFalse);
    });
  });
}
