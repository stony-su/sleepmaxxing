import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/colony_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../domain/entities/colony_state.dart';
import '../domain/entities/creature.dart';
import 'providers.dart';

class OnboardingService {
  final SettingsRepository settings;
  final ColonyRepository colony;
  final DateTime Function() now;

  OnboardingService({
    required this.settings,
    required this.colony,
    DateTime Function()? clock,
  }) : now = clock ?? DateTime.now;

  Future<void> complete({
    required int goalMinutes,
    required int bedtimeMinute,
    required String cultName,
  }) async {
    await settings.setGoalMinutes(goalMinutes);
    await settings.setTypicalBedtimeMinute(bedtimeMinute);
    final name = cultName.trim();
    await settings.setCultName(name.isEmpty ? 'The Drowsing' : name);
    await colony.saveState(ColonyState.initial());
    await colony.addCreature(Species.orbling, now().toUtc());
    await settings.setOnboardingComplete(true);
  }
}

final onboardingServiceProvider = Provider((ref) => OnboardingService(
      settings: ref.watch(settingsRepositoryProvider),
      colony: ref.watch(colonyRepositoryProvider),
    ));
