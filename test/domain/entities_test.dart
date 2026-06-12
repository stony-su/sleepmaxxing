import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/entities/colony_state.dart';
import 'package:slumber_cult/domain/entities/score_breakdown.dart';
import 'package:slumber_cult/domain/entities/sleep_session.dart';

void main() {
  group('ScoreBreakdown', () {
    test('total sums duration + consistency minus penalty, clamped to 0..100', () {
      const b = ScoreBreakdown(durationPoints: 60, consistencyPoints: 40);
      expect(b.total, 100);
      const c = ScoreBreakdown(
          durationPoints: 5, consistencyPoints: 0, disturbancePenalty: 10);
      expect(c.total, 0); // floors at 0
    });

    test('JSON round-trip preserves all fields', () {
      const b = ScoreBreakdown(
          durationPoints: 45,
          consistencyPoints: 28,
          disturbancePenalty: 0,
          coldStart: true);
      final restored = ScoreBreakdown.fromJson(b.toJson());
      expect(restored.durationPoints, 45);
      expect(restored.consistencyPoints, 28);
      expect(restored.disturbancePenalty, 0);
      expect(restored.coldStart, isTrue);
    });
  });

  group('SleepSession', () {
    test('durationMinutes from start/end', () {
      final s = SleepSession(
        startUtc: DateTime.utc(2026, 6, 10, 14, 0), // 23:00 UTC+9
        endUtc: DateTime.utc(2026, 6, 10, 22, 0),
        localOffsetMin: 540,
        type: SessionType.night,
        goalMinutes: 480,
      );
      expect(s.durationMinutes, 480);
    });

    test('bedtimeMinuteOfDay uses the experienced wall clock', () {
      final s = SleepSession(
        startUtc: DateTime.utc(2026, 6, 10, 14, 30), // 23:30 local at UTC+9
        localOffsetMin: 540,
        type: SessionType.night,
        goalMinutes: 480,
      );
      expect(s.bedtimeMinuteOfDay, 23 * 60 + 30);
    });
  });

  group('ColonyState', () {
    test('initial state matches spec', () {
      final s = ColonyState.initial();
      expect(s.vitality, 70);
      expect(s.blessings, 0);
      expect(s.nextArrivalCost, 2);
      expect(s.templeLevel, 1);
      expect(s.devotionXp, 0);
      expect(s.lowNightStreak, 0);
    });

    test('copyWith replaces only given fields', () {
      final s = ColonyState.initial().copyWith(vitality: 55.5, blessings: 3);
      expect(s.vitality, 55.5);
      expect(s.blessings, 3);
      expect(s.nextArrivalCost, 2);
    });
  });
}
