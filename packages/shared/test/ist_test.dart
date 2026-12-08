import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

void main() {
  test('IST date flips at 18:30 UTC, whatever the phone time zone', () {
    expect(istDateString(DateTime.utc(2026, 12, 7, 18, 29)), '2026-12-07');
    expect(istDateString(DateTime.utc(2026, 12, 7, 18, 30)), '2026-12-08');
  });

  test('cutoff message formatting', () {
    expect(formatIsoDate('2026-12-09'), 'Wed, 9 Dec');
    expect(formatHHmm('20:00'), '8:00 PM');
    expect(formatIstTime(DateTime.utc(2026, 12, 8, 1, 25)), '6:55 AM');
  });

  test('date arithmetic', () {
    expect(addDaysIso('2026-12-31', 1), '2027-01-01');
    expect(() => parseIsoDate('9/12/2026'), throwsFormatException);
  });
}
