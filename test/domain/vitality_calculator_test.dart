import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/vitality_calculator.dart';

void main() {
  const calc = VitalityCalculator();

  test('EMA: next = 0.7*V + 0.3*S', () {
    expect(calc.next(current: 70, nightScore: 100), closeTo(79, 0.001));
    expect(calc.next(current: 70, nightScore: 0), closeTo(49, 0.001));
  });

  test('one bad night dents but does not sink vitality', () {
    final v = calc.next(current: 80, nightScore: 20);
    expect(v, closeTo(62, 0.001)); // still Content, not Fading
  });

  test('clamps to 0..100', () {
    expect(calc.next(current: 0, nightScore: 0), 0);
    expect(calc.next(current: 100, nightScore: 100), 100);
  });

  test('series replays EMA from the initial 70', () {
    final s = calc.series([100, 100]);
    expect(s.length, 2);
    expect(s[0], closeTo(79, 0.001));
    expect(s[1], closeTo(85.3, 0.001));
  });

  test('series of empty history is empty', () {
    expect(calc.series([]), isEmpty);
  });

  group('VitalityBand', () {
    test('band boundaries match spec', () {
      expect(VitalityBand.of(80), VitalityBand.thriving);
      expect(VitalityBand.of(79.9), VitalityBand.content);
      expect(VitalityBand.of(50), VitalityBand.content);
      expect(VitalityBand.of(49.9), VitalityBand.ailing);
      expect(VitalityBand.of(30), VitalityBand.ailing);
      expect(VitalityBand.of(29.9), VitalityBand.fading);
    });
  });
}
