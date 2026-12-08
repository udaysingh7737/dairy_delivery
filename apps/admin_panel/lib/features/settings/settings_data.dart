/// Checks the settings form with the same rules as the server
/// (functions/src/api/adminUpdateSettings.ts) so the admin gets a plain
/// message before any call is made. Returns null when everything is valid.
String? validateSettings({required String cutoff, required String lockout, required String windowStart, required String lowBalanceDays}) {
  final time = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');
  for (final (label, value) in [('Cutoff', cutoff), ('Lockout', lockout), ('Window start', windowStart)]) {
    if (!time.hasMatch(value)) return '$label must be a 24-hour time like 20:00.';
  }
  final days = int.tryParse(lowBalanceDays);
  if (days == null || days < 1 || days > 14) return 'Low-balance warning days must be between 1 and 14.';
  if (_minutes(windowStart) >= _minutes(lockout)) return 'The window must start before the lockout.';
  // The cutoff is for tomorrow's order, the window is today's morning: cutoff has to come later in the day.
  if (_minutes(cutoff) <= _minutes(lockout)) return 'The cutoff must be after the lockout.';
  return null;
}

int _minutes(String hhmm) {
  final parts = hhmm.split(':');
  return int.parse(parts[0]) * 60 + int.parse(parts[1]);
}

/// "20:00" → "8:00 PM", for hints under the fields.
String hhmmLabel(String hhmm) {
  final m = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(hhmm);
  if (m == null) return hhmm;
  final h = int.parse(m[1]!);
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:${m[2]} ${h < 12 ? 'AM' : 'PM'}';
}

/// Readable audit-log action names for the table (the actions written by functions/src/api/admin*.ts).
String auditActionLabel(String action) => switch (action) {
  'update_settings' => 'Settings changed',
  'wallet_adjust' => 'Wallet adjusted',
  'resolve_review_delivered' => 'Review: delivered, charged',
  'resolve_review_not_delivered' => 'Review: not delivered',
  'upsert_product' => 'Product saved',
  'upsert_offer' => 'Offer saved',
  'create_rider' => 'Rider added',
  'assign_customer' => 'Customer assigned to route',
  _ => action.replaceAll('_', ' '),
};
