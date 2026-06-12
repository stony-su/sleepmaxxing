import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database.dart';
import '../data/repositories/colony_repository.dart';
import '../data/repositories/session_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../domain/colony_rules.dart';
import '../domain/entities/colony_state.dart';
import '../domain/entities/creature.dart';
import '../domain/sleep_score_engine.dart';

/// Overridden with a real instance in main() and in tests.
final databaseProvider = Provider<AppDatabase>(
    (ref) => throw UnimplementedError('override databaseProvider'));

final sessionRepositoryProvider =
    Provider((ref) => SessionRepository(ref.watch(databaseProvider)));
final colonyRepositoryProvider =
    Provider((ref) => ColonyRepository(ref.watch(databaseProvider)));
final settingsRepositoryProvider =
    Provider((ref) => SettingsRepository(ref.watch(databaseProvider)));

final scoreEngineProvider = Provider((_) => const SleepScoreEngine());
final colonyRulesProvider = Provider((_) => const ColonyRules());

final colonyStateProvider = StreamProvider<ColonyState?>(
    (ref) => ref.watch(colonyRepositoryProvider).watchState());
final creaturesProvider = StreamProvider<List<Creature>>(
    (ref) => ref.watch(colonyRepositoryProvider).watchCreatures());
