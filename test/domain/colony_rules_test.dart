import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/colony_rules.dart';
import 'package:slumber_cult/domain/entities/colony_state.dart';
import 'package:slumber_cult/domain/entities/creature.dart';

Creature c(int id, {Species species = Species.orbling,
    CreatureStatus status = CreatureStatus.present, int day = 1}) =>
  Creature(id: id, species: species, status: status,
      arrivedAtUtc: DateTime.utc(2026, 6, day));

void main() {
  const rules = ColonyRules();

  group('vitality and devotion', () {
    test('vitality moves by EMA and XP accrues by score', () {
      final out = rules.applyNight(
          state: ColonyState.initial(), creatures: [c(1)], nightScore: 100);
      expect(out.state.vitality, closeTo(79, 0.001));
      expect(out.state.devotionXp, 100);
      expect(out.state.templeLevel, 1);
    });

    test('crossing an XP threshold emits TempleLevelUp', () {
      final state = ColonyState.initial().copyWith(devotionXp: 250);
      final out =
          rules.applyNight(state: state, creatures: [c(1)], nightScore: 60);
      expect(out.state.devotionXp, 310);
      expect(out.state.templeLevel, 2);
      expect(out.events.whereType<TempleLevelUp>().single.newLevel, 2);
    });
  });

  group('blessings and arrivals', () {
    test('night >= 80 earns a blessing', () {
      final out = rules.applyNight(
          state: ColonyState.initial(), creatures: [c(1)], nightScore: 80);
      expect(out.state.blessings, 1);
      expect(out.events.whereType<BlessingEarned>(), hasLength(1));
    });

    test('night of 79 earns no blessing', () {
      final out = rules.applyNight(
          state: ColonyState.initial(), creatures: [c(1)], nightScore: 79);
      expect(out.state.blessings, 0);
    });

    test('reaching the arrival cost spends it and escalates the next cost', () {
      final state = ColonyState.initial().copyWith(blessings: 1); // cost is 2
      final out =
          rules.applyNight(state: state, creatures: [c(1)], nightScore: 90);
      expect(out.state.blessings, 0); // 1 + 1 earned - 2 spent
      expect(out.state.nextArrivalCost, 3);
      expect(out.events.whereType<CreatureArrived>(), hasLength(1));
    });

    test('arrival picks the unlocked species with fewest members', () {
      // Two orblings, zero mosskins at level 1 -> mosskin arrives.
      final state = ColonyState.initial().copyWith(blessings: 1);
      final out = rules.applyNight(
          state: state, creatures: [c(1), c(2)], nightScore: 90);
      final arrived = out.events.whereType<CreatureArrived>().single;
      expect(arrived.species, Species.mosskin);
    });

    test('no arrival at the population cap of 12', () {
      final full = [for (var i = 1; i <= 12; i++) c(i)];
      final state = ColonyState.initial().copyWith(blessings: 5);
      final out =
          rules.applyNight(state: state, creatures: full, nightScore: 90);
      expect(out.events.whereType<CreatureArrived>(), isEmpty);
      expect(out.state.blessings, 6); // banked, not spent
    });
  });

  group('departures', () {
    // Score 0 from vitality 30 -> 21 (< 30), builds the streak.
    test('first sub-30 night only builds the streak', () {
      final state = ColonyState.initial().copyWith(vitality: 30);
      final out = rules.applyNight(
          state: state, creatures: [c(1), c(2)], nightScore: 0);
      expect(out.state.lowNightStreak, 1);
      expect(out.events.whereType<CreatureWandered>(), isEmpty);
    });

    test('second consecutive sub-30 night wanders the newest creature', () {
      final state =
          ColonyState.initial().copyWith(vitality: 25, lowNightStreak: 1);
      final out = rules.applyNight(
          state: state,
          creatures: [c(1, day: 1), c(2, day: 5)],
          nightScore: 0);
      final wandered = out.events.whereType<CreatureWandered>().single;
      expect(wandered.creatureId, 2); // most recent arrival
      expect(out.state.lowNightStreak, 0); // streak resets after a departure
    });

    test('the last present creature never wanders', () {
      final state =
          ColonyState.initial().copyWith(vitality: 25, lowNightStreak: 1);
      final out =
          rules.applyNight(state: state, creatures: [c(1)], nightScore: 0);
      expect(out.events.whereType<CreatureWandered>(), isEmpty);
    });

    test('a good night resets the streak', () {
      final state =
          ColonyState.initial().copyWith(vitality: 60, lowNightStreak: 1);
      final out = rules.applyNight(
          state: state, creatures: [c(1), c(2)], nightScore: 80);
      expect(out.state.lowNightStreak, 0);
    });
  });

  group('returns', () {
    test('night >= 70 brings back the longest-wandered creature', () {
      final creatures = [
        c(1, day: 1, status: CreatureStatus.wandered),
        c(2, day: 3, status: CreatureStatus.wandered),
        c(3, day: 5),
      ];
      final out = rules.applyNight(
          state: ColonyState.initial(), creatures: creatures, nightScore: 70);
      final ret = out.events.whereType<CreatureReturned>().single;
      expect(ret.creatureId, 1);
    });

    test('night of 69 brings nobody back', () {
      final creatures = [c(1, status: CreatureStatus.wandered), c(2)];
      final out = rules.applyNight(
          state: ColonyState.initial(), creatures: creatures, nightScore: 69);
      expect(out.events.whereType<CreatureReturned>(), isEmpty);
    });
  });
}
