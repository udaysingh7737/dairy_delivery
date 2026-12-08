/// Small helpers so every fromMap reads database rows / API answers the same way.
///
/// JSON numbers can arrive as doubles (e.g. 6000.0). Money must stay an int, hence [asInt].
int asInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return fallback;
}

int? asIntOrNull(Object? value) => value is num ? value.toInt() : null;

double? asDoubleOrNull(Object? value) => value is num ? value.toDouble() : null;

String asString(Object? value, [String fallback = '']) => value is String ? value : fallback;

String? asStringOrNull(Object? value) => value is String ? value : null;

bool asBool(Object? value, [bool fallback = false]) => value is bool ? value : fallback;

List<String> asStringList(Object? value) => value is List ? value.whereType<String>().toList() : const [];

List<int> asIntList(Object? value) => value is List ? value.whereType<num>().map((n) => n.toInt()).toList() : const [];

Map<String, dynamic> asMap(Object? value) => value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Map<String, dynamic>> asMapList(Object? value) => value is List ? value.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList() : const [];

/// A timestamp column (ISO-8601 text from the database) or epoch ms → DateTime.
DateTime? asDateTime(Object? value) {
  if (value is String) return DateTime.tryParse(value)?.toLocal();
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  return null;
}

/// DateTime → ISO text, for models' toMap (used in tests only: apps never write business data).
String? toIso(DateTime? value) => value?.toUtc().toIso8601String();
