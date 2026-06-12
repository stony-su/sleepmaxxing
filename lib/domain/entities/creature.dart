enum Species { orbling, mosskin, lanterneye, whisperwing, inkmaw, starspawn }

enum CreatureStatus { present, wandered }

class Creature {
  final int? id;
  final Species species;
  final DateTime arrivedAtUtc;
  final CreatureStatus status;

  const Creature({
    this.id,
    required this.species,
    required this.arrivedAtUtc,
    this.status = CreatureStatus.present,
  });

  Creature copyWith({CreatureStatus? status}) => Creature(
        id: id,
        species: species,
        arrivedAtUtc: arrivedAtUtc,
        status: status ?? this.status,
      );
}
