import 'package:shared/shared.dart';

import 'device_clock.dart';

/// "What time is it on the SERVER?" without asking the server.
///
/// Same formula the server uses for offline taps (functions/src/domain/lockout.ts):
///   serverNow = anchor.serverTimeMs + (elapsedNow − anchor.elapsedMs)
/// elapsedRealtime can't be changed by the rider, so neither can this.
/// Returns null after a reboot (elapsedRealtime restarted, so the anchor no
/// longer applies) — the app then needs a fresh anchor from the server.
int? serverNowMs(SyncAnchor anchor, ClockReading now) {
  if (now.bootCount != anchor.bootCount) return null;
  return anchor.serverTimeMs + (now.elapsedMs - anchor.elapsedMs);
}

/// Epoch ms of [hhmm] IST on [date] (YYYY-MM-DD). IST is UTC+05:30, no DST.
int istTimeToMs(String date, String hhmm) {
  final d = parseIsoDate(date);
  final parts = hhmm.split(':');
  return DateTime.utc(
    d.year,
    d.month,
    d.day,
    int.parse(parts[0]),
    int.parse(parts[1]),
  ).subtract(const Duration(hours: 5, minutes: 30)).millisecondsSinceEpoch;
}

/// True once the delivery window has closed, judged by anchor-adjusted
/// server time. Null when it can't be known (rebooted since the anchor).
bool? isPastLockout({required SyncAnchor anchor, required ClockReading now, required String lockout}) {
  final server = serverNowMs(anchor, now);
  if (server == null) return null;
  return server >= istTimeToMs(anchor.date, lockout);
}
