import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/audio_controller.dart';

void main() {
  const total = Duration(minutes: 30);

  test('full volume until 2 minutes before the fade deadline', () {
    expect(fadeMultiplier(elapsed: Duration.zero, total: total), 1);
    expect(fadeMultiplier(elapsed: const Duration(minutes: 28), total: total),
        1);
  });

  test('linear fade across the final 2 minutes', () {
    expect(fadeMultiplier(elapsed: const Duration(minutes: 29), total: total),
        closeTo(0.5, 0.001));
  });

  test('silent at and after the deadline', () {
    expect(fadeMultiplier(elapsed: const Duration(minutes: 30), total: total),
        0);
    expect(fadeMultiplier(elapsed: const Duration(minutes: 45), total: total),
        0);
  });

  test('manifest has 6 ambient sounds with unique ids', () {
    expect(ambientSounds, hasLength(6));
    expect(ambientSounds.map((s) => s.id).toSet(), hasLength(6));
  });
}
