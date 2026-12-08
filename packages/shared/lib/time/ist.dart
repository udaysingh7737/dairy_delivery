import 'package:intl/intl.dart';

// Formatting uses the built-in 'en_US' locale: it needs no initialisation and
// prints 'Wed, 9 Dec' and '8:00 PM' exactly as in the app copy.

/// IST helpers for DISPLAY ONLY.
///
/// Business decisions (cutoff, lockout, which date is "tomorrow") are made by
/// Cloud Functions on the server clock. The apps only format dates the server
/// gave them, and show times in IST whatever time zone the phone is set to.
/// IST is UTC+05:30 with no daylight saving, so a fixed offset is exact.
const Duration istOffset = Duration(hours: 5, minutes: 30);

/// The IST wall-clock time for [instant] (defaults to now), as a UTC-flagged
/// DateTime so that formatting it never applies the phone's own time zone.
DateTime toIst([DateTime? instant]) => (instant ?? DateTime.now()).toUtc().add(istOffset);

/// 'YYYY-MM-DD' in IST for [instant]. For display and for querying with a
/// date the server also uses; it is not used to decide business rules.
String istDateString([DateTime? instant]) => isoDate(toIst(instant));

/// Formats a UTC-flagged date as 'YYYY-MM-DD'.
String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// '2026-12-09' → DateTime.utc(2026, 12, 9). Throws on a malformed string.
DateTime parseIsoDate(String date) {
  final parts = date.split('-');
  if (parts.length != 3) throw FormatException('Not a YYYY-MM-DD date', date);
  return DateTime.utc(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
}

String addDaysIso(String date, int days) => isoDate(parseIsoDate(date).add(Duration(days: days)));

/// '2026-12-09' → 'Wed, 9 Dec' (the format used in cutoff messages).
String formatIsoDate(String date, {String pattern = 'EEE, d MMM'}) => DateFormat(pattern, 'en_US').format(parseIsoDate(date));

/// An instant → '6:55 AM' in IST.
String formatIstTime(DateTime instant) => DateFormat('h:mm a', 'en_US').format(toIst(instant));

/// An instant → '9 Dec, 6:55 AM' in IST.
String formatIstDateTime(DateTime instant) => DateFormat('d MMM, h:mm a', 'en_US').format(toIst(instant));

/// '20:00' → '8:00 PM'.
String formatHHmm(String hhmm) {
  final parts = hhmm.split(':');
  final d = DateTime.utc(2000, 1, 1, int.parse(parts[0]), int.parse(parts[1]));
  return DateFormat('h:mm a', 'en_US').format(d);
}
