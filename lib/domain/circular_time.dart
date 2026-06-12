import 'dart:math';

/// Mean of minute-of-day values (0-1439) on the 24h circle.
/// Bedtimes straddling midnight average correctly (23:30 & 00:30 -> 00:00).
int circularMeanMinuteOfDay(List<int> minutes) {
  assert(minutes.isNotEmpty);
  var x = 0.0, y = 0.0;
  for (final m in minutes) {
    final a = m / 1440 * 2 * pi;
    x += cos(a);
    y += sin(a);
  }
  var angle = atan2(y, x);
  if (angle < 0) angle += 2 * pi;
  return (angle / (2 * pi) * 1440).round() % 1440;
}

/// Shortest distance between two minute-of-day values on the 24h circle (0-720).
int circularDistanceMinutes(int a, int b) {
  final d = (a - b).abs() % 1440;
  return min(d, 1440 - d);
}
