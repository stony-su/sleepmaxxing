import 'entities/colony_state.dart';
import 'entities/creature.dart';
import 'temple_progression.dart';
import 'vitality_calculator.dart';

sealed class ColonyEvent {
  const ColonyEvent();
}

class BlessingEarned extends ColonyEvent {
  const BlessingEarned();
}

class CreatureArrived extends ColonyEvent {
  final Species species;
  const CreatureArrived(this.species);
}

class CreatureReturned extends ColonyEvent {
  final int creatureId;
  const CreatureReturned(this.creatureId);
}

class CreatureWandered extends ColonyEvent {
  final int creatureId;
  const CreatureWandered(this.creatureId);
}

class TempleLevelUp extends ColonyEvent {
  final int newLevel;
  const TempleLevelUp(this.newLevel);
}

class NightOutcome {
  final ColonyState state;
  final List<ColonyEvent> events;
  const NightOutcome({required this.state, required this.events});
}

class ColonyRules {
  static const populationCap = 12;
  static const blessingScore = 80;
  static const returnScore = 70;
  static const fadingThreshold = 30.0;

  const ColonyRules();

  /// Applies one scored night. [creatures] is the full roster (present and
  /// wandered) ordered by arrival. Pure: persistence happens in the caller.
  NightOutcome applyNight({
    required ColonyState state,
    required List<Creature> creatures,
    required int nightScore,
  }) {
    final events = <ColonyEvent>[];
    var s = state;

    // 1. Vitality (EMA).
    final newVitality = const VitalityCalculator()
        .next(current: s.vitality, nightScore: nightScore);
    s = s.copyWith(vitality: newVitality);

    // 2. Devotion XP and temple level.
    final newXp = s.devotionXp + TempleProgression.xpForNight(nightScore);
    final newLevel = TempleProgression.levelFor(newXp);
    if (newLevel > s.templeLevel) events.add(TempleLevelUp(newLevel));
    s = s.copyWith(devotionXp: newXp, templeLevel: newLevel);

    // 3. Blessing for a great night.
    if (nightScore >= blessingScore) {
      s = s.copyWith(blessings: s.blessings + 1);
      events.add(const BlessingEarned());
    }

    // 4. A wanderer returns on a good night (longest-wandered first;
    //    list is arrival-ordered, so the first wandered entry qualifies).
    if (nightScore >= returnScore) {
      final wandered =
          creatures.where((cr) => cr.status == CreatureStatus.wandered);
      if (wandered.isNotEmpty) {
        events.add(CreatureReturned(wandered.first.id!));
      }
    }

    // 5. New arrival if blessings cover the cost and there is room.
    if (s.blessings >= s.nextArrivalCost &&
        creatures.length < populationCap) {
      final species = _pickSpecies(s.templeLevel, creatures);
      s = s.copyWith(
        blessings: s.blessings - s.nextArrivalCost,
        nextArrivalCost: s.nextArrivalCost + 1,
      );
      events.add(CreatureArrived(species));
    }

    // 6. Departure after two consecutive sub-30 nights (never the last one).
    if (newVitality < fadingThreshold) {
      final streak = s.lowNightStreak + 1;
      final present = creatures
          .where((cr) => cr.status == CreatureStatus.present)
          .toList();
      if (streak >= 2 && present.length > 1) {
        events.add(CreatureWandered(present.last.id!)); // newest arrival
        s = s.copyWith(lowNightStreak: 0);
      } else {
        s = s.copyWith(lowNightStreak: streak);
      }
    } else {
      s = s.copyWith(lowNightStreak: 0);
    }

    return NightOutcome(state: s, events: events);
  }

  Species _pickSpecies(int templeLevel, List<Creature> creatures) {
    final unlocked = TempleProgression.unlockedSpecies(templeLevel);
    var best = unlocked.first;
    var bestCount = 1 << 30;
    for (final sp in unlocked) {
      final count = creatures.where((cr) => cr.species == sp).length;
      if (count < bestCount) {
        best = sp;
        bestCount = count;
      }
    }
    return best;
  }
}
