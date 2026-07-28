import 'package:flutter_test/flutter_test.dart';
import 'package:flutterdour/common_functions.dart';

void main() {
  group('mergeAttendanceIntoRecapMonth', () {
    test('preserves N/R when writing attendance', () {
      final merged = mergeAttendanceIntoRecapMonth('N-12.5,R-3,P-4,A-1', 10, 2);
      expect(merged, 'N-12.5,R-3,P-10,A-2');
    });

    test('does not delete N/R when attendance becomes empty', () {
      final merged = mergeAttendanceIntoRecapMonth('N-5,R-2,P-1', 0, 0);
      expect(merged, 'N-5,R-2');
    });

    test('creates P/A only when no existing month', () {
      final merged = mergeAttendanceIntoRecapMonth(null, 3, 1);
      expect(merged, 'P-3,A-1');
    });
  });

  group('mergeLevelsIntoRecapMonth', () {
    test('restores wiped N/R while keeping P/A', () {
      final merged = mergeLevelsIntoRecapMonth('P-8,A-2', 12.5, 3);
      expect(merged, 'N-12.5,R-3,P-8,A-2');
    });
  });

  group('recapMonthMissingLevels', () {
    test('detects attendance-only wiped months', () {
      expect(recapMonthMissingLevels('P-5,A-1'), isTrue);
      expect(recapMonthMissingLevels('N-2,P-5'), isFalse);
      expect(recapMonthMissingLevels(null), isTrue);
    });
  });
}
