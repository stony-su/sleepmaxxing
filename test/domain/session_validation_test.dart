import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/session_validation.dart';

void main() {
  final start = DateTime.utc(2026, 6, 10, 22, 0);

  test('under 30 minutes is a false start', () {
    final check = checkNightSession(
        startUtc: start, endUtc: start.add(const Duration(minutes: 29)));
    expect(check, isA<FalseStart>());
  });

  test('exactly 30 minutes is valid', () {
    final check = checkNightSession(
        startUtc: start, endUtc: start.add(const Duration(minutes: 30)));
    expect(check, isA<SessionOk>());
  });

  test('exactly 14 hours is valid', () {
    final check = checkNightSession(
        startUtc: start, endUtc: start.add(const Duration(hours: 14)));
    expect(check, isA<SessionOk>());
  });

  test('over 14 hours suggests a trimmed end time', () {
    final check = checkNightSession(
        startUtc: start, endUtc: start.add(const Duration(hours: 20)));
    expect(check, isA<OverlongSession>());
    expect((check as OverlongSession).suggestedEndUtc,
        start.add(const Duration(hours: 14)));
  });
}
