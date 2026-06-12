import 'entities/creature.dart';

abstract final class TempleProgression {
  /// XP required to *reach* each level; index 0 = level 1.
  static const levelThresholds = [0, 300, 800, 1500, 2400];

  static const speciesUnlockLevel = {
    Species.orbling: 1,
    Species.mosskin: 1,
    Species.lanterneye: 2,
    Species.whisperwing: 3,
    Species.inkmaw: 4,
    Species.starspawn: 5,
  };

  static int xpForNight(int nightScore) => nightScore;

  static int levelFor(int devotionXp) {
    var level = 1;
    for (var i = 0; i < levelThresholds.length; i++) {
      if (devotionXp >= levelThresholds[i]) level = i + 1;
    }
    return level;
  }

  static List<Species> unlockedSpecies(int templeLevel) => Species.values
      .where((s) => speciesUnlockLevel[s]! <= templeLevel)
      .toList();
}
