import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/application/onboarding_service.dart';
import 'package:slumber_cult/data/database.dart';
import 'package:slumber_cult/data/repositories/colony_repository.dart';
import 'package:slumber_cult/data/repositories/settings_repository.dart';
import 'package:slumber_cult/domain/entities/creature.dart';

import '../helpers/test_db.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = openTestDb());
  tearDown(() => db.close());

  test('complete() saves settings, initial colony, and the first Somnling',
      () async {
    final colony = ColonyRepository(db);
    final settings = SettingsRepository(db);
    final service = OnboardingService(
        settings: settings,
        colony: colony,
        clock: () => DateTime.utc(2026, 6, 11, 12));

    await service.complete(
        goalMinutes: 450, bedtimeMinute: 1350, cultName: '  Night Friends ');

    expect(await settings.goalMinutes(), 450);
    expect(await settings.typicalBedtimeMinute(), 1350);
    expect(await settings.cultName(), 'Night Friends'); // trimmed
    expect(await settings.onboardingComplete(), isTrue);

    final state = (await colony.getState())!;
    expect(state.vitality, 70);
    final roster = await colony.getCreatures();
    expect(roster.single.species, Species.orbling);
    expect(roster.single.status, CreatureStatus.present);
  });

  test('blank cult name falls back to the default', () async {
    final service = OnboardingService(
        settings: SettingsRepository(db), colony: ColonyRepository(db));
    await service.complete(
        goalMinutes: 480, bedtimeMinute: 1380, cultName: '   ');
    expect(await SettingsRepository(db).cultName(), 'The Drowsing');
  });
}
