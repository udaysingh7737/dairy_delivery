import 'package:flutter_test/flutter_test.dart';
import 'package:rider_app/core/device_clock.dart';
import 'package:rider_app/core/server_clock.dart';
import 'package:shared/shared.dart';

void main() {
  // Anchor taken at 06:00 IST on 8 Dec (= 00:30 UTC), when the phone had been up 1,000,000 ms.
  final sixAm = DateTime.utc(2026, 12, 8, 0, 30).millisecondsSinceEpoch;
  final anchor = SyncAnchor(serverTimeMs: sixAm, riderId: 'r', date: '2026-12-08', elapsedMs: 1000000, bootCount: 5, sig: 's');

  test('server time moves with elapsedRealtime, not the phone clock', () {
    const fiftyNineMinLater = ClockReading(elapsedMs: 1000000 + 59 * 60000, bootCount: 5);
    expect(serverNowMs(anchor, fiftyNineMinLater), sixAm + 59 * 60000);
    expect(isPastLockout(anchor: anchor, now: fiftyNineMinLater, lockout: '07:00'), isFalse);
  });

  test('07:00 IST by anchor time closes the window', () {
    const sixtyMinLater = ClockReading(elapsedMs: 1000000 + 60 * 60000, bootCount: 5);
    expect(isPastLockout(anchor: anchor, now: sixtyMinLater, lockout: '07:00'), isTrue);
  });

  test('after a reboot the anchor no longer applies', () {
    const rebooted = ClockReading(elapsedMs: 5000, bootCount: 6);
    expect(serverNowMs(anchor, rebooted), isNull);
    expect(isPastLockout(anchor: anchor, now: rebooted, lockout: '07:00'), isNull);
  });

  test('IST wall time to epoch', () {
    expect(istTimeToMs('2026-12-08', '07:00'), DateTime.utc(2026, 12, 8, 1, 30).millisecondsSinceEpoch);
  });
}
