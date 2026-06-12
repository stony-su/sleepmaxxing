import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/session_service.dart';
import 'package:slumber_cult/domain/colony_rules.dart';
import 'package:slumber_cult/domain/entities/creature.dart';
import 'package:slumber_cult/domain/entities/score_breakdown.dart';
import 'package:slumber_cult/domain/entities/sleep_session.dart';
import 'package:slumber_cult/ui/sleep/morning_summary_screen.dart';
import 'package:slumber_cult/ui/theme.dart';

SleepSession session() => SleepSession(
      id: 1,
      startUtc: DateTime.utc(2026, 6, 10, 22),
      endUtc: DateTime.utc(2026, 6, 11, 6),
      localOffsetMin: 0,
      type: SessionType.night,
      goalMinutes: 480,
    );

Future<void> pump(WidgetTester tester, MorningResult result) =>
    tester.pumpWidget(MaterialApp(
        theme: buildTheme(),
        home: MorningSummaryScreen(result: result)));

void main() {
  testWidgets('shows score, breakdown, vitality, and event flavor',
      (tester) async {
    await pump(
        tester,
        MorningResult(
          session: session(),
          breakdown: const ScoreBreakdown(
              durationPoints: 60, consistencyPoints: 40),
          vitalityBefore: 70,
          vitalityAfter: 79,
          events: const [
            BlessingEarned(),
            CreatureArrived(Species.mosskin),
          ],
        ));
    expect(find.text('Rite of Dawn'), findsOneWidget);
    expect(find.text('100'), findsOneWidget); // the score
    expect(find.textContaining('8h 00m'), findsOneWidget);
    expect(find.textContaining('70 → 79'), findsOneWidget);
    expect(find.text('A blessing settles over the temple.'), findsOneWidget);
    expect(find.textContaining('mosskin'), findsOneWidget);
    expect(find.textContaining('Tip:'), findsOneWidget);
  });

  testWidgets('cold start swaps the consistency row for learning copy',
      (tester) async {
    await pump(
        tester,
        MorningResult(
          session: session(),
          breakdown: const ScoreBreakdown(
              durationPoints: 100, consistencyPoints: 0, coldStart: true),
          vitalityBefore: 70,
          vitalityAfter: 79,
          events: const [],
        ));
    expect(find.textContaining('still learning your rhythm'), findsOneWidget);
    expect(find.textContaining('Consistency'), findsNothing);
  });

  testWidgets('duplicate night explains the unscored rest', (tester) async {
    await pump(
        tester,
        MorningResult(
          session: session(),
          breakdown: null,
          vitalityBefore: 70,
          vitalityAfter: 70,
          events: const [],
          alreadyScoredTonight: true,
        ));
    expect(find.textContaining('already received'), findsOneWidget);
  });
}
