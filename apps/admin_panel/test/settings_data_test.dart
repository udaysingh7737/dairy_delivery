import 'package:admin_panel/features/settings/settings_data.dart';
import 'package:flutter_test/flutter_test.dart';

String? check({String cutoff = '20:00', String lockout = '07:00', String start = '05:00', String days = '2'}) =>
    validateSettings(cutoff: cutoff, lockout: lockout, windowStart: start, lowBalanceDays: days);

void main() {
  test('defaults are valid', () => expect(check(), isNull));
  test('times must be HH:mm', () {
    expect(check(cutoff: '8pm'), contains('Cutoff'));
    expect(check(lockout: '25:00'), contains('Lockout'));
    expect(check(start: '5:00'), contains('Window start'));
  });
  test('window must start before lockout', () => expect(check(start: '07:00'), contains('start before')));
  test('cutoff must be after lockout', () => expect(check(cutoff: '06:00'), contains('after the lockout')));
  test('low balance days 1–14', () {
    expect(check(days: '0'), isNotNull);
    expect(check(days: '15'), isNotNull);
    expect(check(days: 'x'), isNotNull);
    expect(check(days: '14'), isNull);
  });
  test('hhmmLabel', () {
    expect(hhmmLabel('20:00'), '8:00 PM');
    expect(hhmmLabel('00:30'), '12:30 AM');
    expect(hhmmLabel('12:05'), '12:05 PM');
  });
}
