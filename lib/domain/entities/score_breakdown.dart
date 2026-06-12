class ScoreBreakdown {
  final int durationPoints; // 0–60 normally; 0–100 when coldStart
  final int consistencyPoints; // 0–40; always 0 when coldStart
  final int disturbancePenalty; // 0 in Phase 1 (Phase 2: up to 10)
  final bool coldStart;

  const ScoreBreakdown({
    required this.durationPoints,
    required this.consistencyPoints,
    this.disturbancePenalty = 0,
    this.coldStart = false,
  });

  int get total =>
      (durationPoints + consistencyPoints - disturbancePenalty).clamp(0, 100);

  Map<String, dynamic> toJson() => {
        'durationPoints': durationPoints,
        'consistencyPoints': consistencyPoints,
        'disturbancePenalty': disturbancePenalty,
        'coldStart': coldStart,
      };

  factory ScoreBreakdown.fromJson(Map<String, dynamic> json) => ScoreBreakdown(
        durationPoints: json['durationPoints'] as int,
        consistencyPoints: json['consistencyPoints'] as int,
        disturbancePenalty: json['disturbancePenalty'] as int? ?? 0,
        coldStart: json['coldStart'] as bool? ?? false,
      );
}
