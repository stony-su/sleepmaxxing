enum VitalityBand {
  thriving,
  content,
  ailing,
  fading;

  static VitalityBand of(double vitality) {
    if (vitality >= 80) return thriving;
    if (vitality >= 50) return content;
    if (vitality >= 30) return ailing;
    return fading;
  }
}

class VitalityCalculator {
  static const double initial = 70;

  const VitalityCalculator();

  double next({required double current, required int nightScore}) =>
      (0.7 * current + 0.3 * nightScore).clamp(0.0, 100.0);

  /// Replays the EMA over a chronological score history, starting from
  /// [initial]. Element i is the vitality after night i.
  List<double> series(List<int> scores) {
    var v = initial;
    return [for (final s in scores) v = next(current: v, nightScore: s)];
  }
}
