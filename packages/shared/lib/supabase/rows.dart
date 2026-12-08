import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';

/// Postgres columns are snake_case (`total_paise`); the models read camelCase keys
/// (`totalPaise`). This converts the TOP-LEVEL keys of a row. JSON columns (items,
/// proof, address ...) are stored in camelCase already and are left alone.
Map<String, dynamic> camelRow(Map row) => {for (final e in row.entries) _camel(e.key as String): e.value};

String _camel(String snake) => snake.replaceAllMapped(RegExp(r'_([a-z])'), (m) => m[1]!.toUpperCase());

/// Live rows of a table: emits the whole list every time something in it changes
/// (Supabase Realtime, which applies the row-level-security policies per user).
///
/// Realtime allows ONE filter per stream ([eq]); anything more specific is
/// filtered on the phone by the caller. [pk] is the table's primary key column(s).
Stream<List<Map<String, dynamic>>> liveRows(
  String table, {
  List<String> pk = const ['id'],
  String? eq,
  Object? eqValue,
  String? orderBy,
  bool descending = false,
  int? limit,
}) {
  final base = supa.from(table).stream(primaryKey: pk);
  SupabaseStreamBuilder stream = eq != null ? base.eq(eq, eqValue!) : base;
  if (orderBy != null) stream = stream.order(orderBy, ascending: !descending);
  if (limit != null) stream = stream.limit(limit);
  return stream.map((rows) => rows.map(camelRow).toList());
}

/// One row (or null) as a live stream, by primary-key value.
Stream<Map<String, dynamic>?> liveRow(String table, {required String column, required Object value}) =>
    liveRows(table, pk: [column], eq: column, eqValue: value).map((rows) => rows.isEmpty ? null : rows.first);
