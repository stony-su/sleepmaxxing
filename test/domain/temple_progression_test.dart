import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/entities/creature.dart';
import 'package:slumber_cult/domain/temple_progression.dart';

void main() {
  group('levelFor', () {
    test('threshold boundaries', () {
      expect(TempleProgression.levelFor(0), 1);
      expect(TempleProgression.levelFor(299), 1);
      expect(TempleProgression.levelFor(300), 2);
      expect(TempleProgression.levelFor(799), 2);
      expect(TempleProgression.levelFor(800), 3);
      expect(TempleProgression.levelFor(1500), 4);
      expect(TempleProgression.levelFor(2400), 5);
      expect(TempleProgression.levelFor(99999), 5); // level 5 is max
    });
  });

  test('xpForNight equals the night score', () {
    expect(TempleProgression.xpForNight(0), 0);
    expect(TempleProgression.xpForNight(85), 85);
  });

  group('unlockedSpecies', () {
    test('level 1 unlocks orbling and mosskin', () {
      expect(TempleProgression.unlockedSpecies(1),
          [Species.orbling, Species.mosskin]);
    });

    test('level 5 unlocks everything', () {
      expect(TempleProgression.unlockedSpecies(5), Species.values);
    });

    test('level 3 excludes inkmaw and starspawn', () {
      final unlocked = TempleProgression.unlockedSpecies(3);
      expect(unlocked, contains(Species.whisperwing));
      expect(unlocked, isNot(contains(Species.inkmaw)));
      expect(unlocked, isNot(contains(Species.starspawn)));
    });
  });
}
