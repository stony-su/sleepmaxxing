class ColonyState {
  final double vitality; // 0–100, EMA of nightly scores
  final int blessings; // earned by nights >= 80, spent on arrivals
  final int nextArrivalCost; // 2, then 3, 4, 5, ...
  final int templeLevel; // 1–5
  final int devotionXp;
  final int lowNightStreak; // consecutive nights ending with vitality < 30

  const ColonyState({
    required this.vitality,
    required this.blessings,
    required this.nextArrivalCost,
    required this.templeLevel,
    required this.devotionXp,
    required this.lowNightStreak,
  });

  factory ColonyState.initial() => const ColonyState(
        vitality: 70,
        blessings: 0,
        nextArrivalCost: 2,
        templeLevel: 1,
        devotionXp: 0,
        lowNightStreak: 0,
      );

  ColonyState copyWith({
    double? vitality,
    int? blessings,
    int? nextArrivalCost,
    int? templeLevel,
    int? devotionXp,
    int? lowNightStreak,
  }) =>
      ColonyState(
        vitality: vitality ?? this.vitality,
        blessings: blessings ?? this.blessings,
        nextArrivalCost: nextArrivalCost ?? this.nextArrivalCost,
        templeLevel: templeLevel ?? this.templeLevel,
        devotionXp: devotionXp ?? this.devotionXp,
        lowNightStreak: lowNightStreak ?? this.lowNightStreak,
      );
}
