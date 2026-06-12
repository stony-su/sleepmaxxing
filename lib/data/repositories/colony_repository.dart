import 'package:drift/drift.dart';

import '../../domain/entities/colony_state.dart';
import '../../domain/entities/creature.dart';
import '../database.dart';

class ColonyRepository {
  final AppDatabase db;
  ColonyRepository(this.db);

  ColonyState _mapState(ColonyStateRow r) => ColonyState(
        vitality: r.vitality,
        blessings: r.blessings,
        nextArrivalCost: r.nextArrivalCost,
        templeLevel: r.templeLevel,
        devotionXp: r.devotionXp,
        lowNightStreak: r.lowNightStreak,
      );

  Creature _mapCreature(CreatureRow r) => Creature(
        id: r.id,
        species: r.species,
        arrivedAtUtc: r.arrivedAtUtc.toUtc(),
        status: r.status,
      );

  Future<ColonyState?> getState() async {
    final row = await db.select(db.colonyStates).getSingleOrNull();
    return row == null ? null : _mapState(row);
  }

  Future<void> saveState(ColonyState s) =>
      db.into(db.colonyStates).insertOnConflictUpdate(ColonyStateRow(
            id: 1,
            vitality: s.vitality,
            blessings: s.blessings,
            nextArrivalCost: s.nextArrivalCost,
            templeLevel: s.templeLevel,
            devotionXp: s.devotionXp,
            lowNightStreak: s.lowNightStreak,
          ));

  Stream<ColonyState?> watchState() => db
      .select(db.colonyStates)
      .watchSingleOrNull()
      .map((r) => r == null ? null : _mapState(r));

  /// Roster ordered by arrival, then id — the order ColonyRules expects.
  Future<List<Creature>> getCreatures() async {
    final rows = await (db.select(db.creatures)
          ..orderBy([
            (t) => OrderingTerm.asc(t.arrivedAtUtc),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
    return rows.map(_mapCreature).toList();
  }

  Stream<List<Creature>> watchCreatures() => (db.select(db.creatures)
        ..orderBy([
          (t) => OrderingTerm.asc(t.arrivedAtUtc),
          (t) => OrderingTerm.asc(t.id),
        ]))
      .watch()
      .map((rows) => rows.map(_mapCreature).toList());

  Future<int> addCreature(Species species, DateTime arrivedAtUtc) =>
      db.into(db.creatures).insert(CreaturesCompanion.insert(
            species: species,
            arrivedAtUtc: arrivedAtUtc,
            status: CreatureStatus.present,
          ));

  Future<void> setCreatureStatus(int id, CreatureStatus status) =>
      (db.update(db.creatures)..where((t) => t.id.equals(id)))
          .write(CreaturesCompanion(status: Value(status)));
}
