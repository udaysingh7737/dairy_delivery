import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:shared/shared.dart';

import '../../../core/db/rider_db.dart';
import '../../../core/device_clock.dart';
import '../../../core/stop_items.dart';

/// Shift start and route refresh: server → Drift. Screens read only Drift,
/// so they work the same with or without signal.
class ShiftRepository {
  ShiftRepository({required RiderDb db, required FunctionsClient functions, required Queries queries, required DeviceClock clock})
    : _db = db,
      _functions = functions,
      _queries = queries,
      _clock = clock;

  final RiderDb _db;
  final FunctionsClient _functions;
  final Queries _queries;
  final DeviceClock _clock;

  /// Needs network. Gets a fresh signed anchor (server time + this phone's
  /// elapsedRealtime/bootCount), the lockout time and today's route.
  /// "Today" is the anchor's date: the server's IST date, not the phone's.
  Future<void> startShift() async {
    final reading = await _clock.read();
    final anchor = await _functions.getSyncAnchor(elapsedMs: reading.elapsedMs, bootCount: reading.bootCount);
    final settingsRow = await supa.from('settings').select().eq('id', 'ops').maybeSingle();
    final settings = settingsRow == null ? const OpsSettings() : OpsSettings.fromMap(camelRow(settingsRow));
    await refreshRoute(riderId: anchor.riderId, date: anchor.date);
    await _db.saveShift(riderId: anchor.riderId, date: anchor.date, anchorJson: jsonEncode(anchor.toMap()), lockout: settings.lockout);
  }

  /// Re-reads today's stops from the server (statuses change as events sync).
  /// A plain request, not a cached stream: when offline this throws instead of
  /// returning stale data, and the caller keeps the Drift copy.
  Future<void> refreshRoute({required String riderId, required String date}) async {
    final orders = await _queries.riderRouteOnce(riderId, date);
    final rows = [for (final o in orders) _toRow(Order.fromMap(o['id'] as String, o))];
    await _db.replaceStops(date, rows);
  }

  StopsCompanion _toRow(Order o) => StopsCompanion.insert(
    orderId: o.id,
    date: o.date,
    stopSeq: o.stopSeq ?? 0,
    customerName: o.customerName,
    addressText: o.address?.text ?? '',
    lat: Value(o.address?.lat),
    lng: Value(o.address?.lng),
    instructions: o.instructions,
    itemsJson: StopItem.encode(o.items),
    serverStatus: o.status,
    reason: Value(o.reason),
  );
}
