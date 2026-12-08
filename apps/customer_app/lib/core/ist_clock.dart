import 'package:shared/shared.dart';

/// "Today", "tomorrow" and "is it past cutoff" for DISPLAY in the app.
///
/// The server decides every business rule (it moves a late skip, rejects a
/// late add-on, locks orders). The app only uses this to pick which order to
/// show and to grey out buttons early so the customer isn't surprised.
class IstClock {
  const IstClock();

  String today() => istDateString();
  String tomorrow() => addDaysIso(today(), 1);

  bool isPastCutoff(String cutoff) {
    final now = toIst();
    final parts = cutoff.split(':');
    return now.hour * 60 + now.minute >= int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  /// Mirrors the server rule so a date picker can start at the right day.
  String firstEditableDate(String cutoff) => addDaysIso(today(), isPastCutoff(cutoff) ? 2 : 1);
}
