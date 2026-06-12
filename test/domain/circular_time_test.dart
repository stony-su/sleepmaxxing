import 'package:flutter_test/flutter_test.dart';
import 'package:slumber_cult/domain/circular_time.dart';

void main() {
  group('circularMeanMinuteOfDay', () {
    test('identical values return that value', () {
      expect(circularMeanMinuteOfDay([1380, 1380, 1380]), 1380); // 23:00
    });

    test('values straddling midnight average to midnight', () {
      // 23:30 and 00:30 -> 00:00, NOT 12:00
      expect(circularMeanMinuteOfDay([1410, 30]), 0);
    });

    test('simple same-side average', () {
      expect(circularMeanMinuteOfDay([1320, 1380]), 1350); // 22:00 & 23:00 -> 22:30
    });
  });

  group('circularDistanceMinutes', () {
    test('plain distance on the same side', () {
      expect(circularDistanceMinutes(1380, 1320), 60);
    });

    test('wraps around midnight', () {
      expect(circularDistanceMinutes(1410, 30), 60); // 23:30 vs 00:30
    });

    test('max distance is 720', () {
      expect(circularDistanceMinutes(0, 720), 720);
    });
  });
}
