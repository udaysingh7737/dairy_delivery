import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'rider_db.g.dart';

/// Regenerate rider_db.g.dart after changing a table:
///   dart run build_runner build --force-jit
/// (--force-jit: sqlite3 3.x uses build hooks, which the AOT build script can't compile.)
///
/// Local SQLite store (Drift). The rider works where there is often no
/// signal, so everything the morning needs lives here:
///   - Stops: today's route as last fetched from the server (an offline copy
///     of the `orders` query, not a second source of truth: it is replaced
///     on every refresh).
///   - Shifts: the signed sync anchor + lockout time for today's shift.
///   - PendingEvents: every tap, written BEFORE anything is sent.

/// One stop of today's route (a copy of an `orders` doc).
class Stops extends Table {
  TextColumn get orderId => text()();
  TextColumn get date => text()();
  IntColumn get stopSeq => integer()();
  TextColumn get customerName => text()();
  TextColumn get addressText => text()();
  RealColumn get lat => real().nullable()();
  RealColumn get lng => real().nullable()();
  TextColumn get instructions => text()();

  /// Items as JSON: [{productId, name, unit, qty}] (see core/stop_items.dart).
  TextColumn get itemsJson => text()();

  /// Order status on the server when last fetched or synced.
  TextColumn get serverStatus => text()();
  TextColumn get reason => text().nullable()();

  @override
  Set<Column> get primaryKey => {orderId};
}

/// The current shift. Always one row (id = 1); a new shift start replaces it.
class Shifts extends Table {
  IntColumn get id => integer()();
  TextColumn get riderId => text()();
  TextColumn get date => text()(); // IST business date FROM THE SERVER anchor
  TextColumn get anchorJson => text()();
  TextColumn get lockout => text()(); // 'HH:mm' from settings/ops

  @override
  Set<Column> get primaryKey => {id};
}

/// Event states:
///   locating - tapped; waiting (max ~20 s) for a GPS fix. Not sent yet.
///   pending  - ready to send; stays here while offline or on server errors.
///   done     - server answered ok / duplicate.
///   rejected - server refused it for good (e.g. not your order). Shown to the rider.
abstract final class EventState {
  static const locating = 'locating';
  static const pending = 'pending';
  static const done = 'done';
  static const rejected = 'rejected';
}

/// CLAUDE.md `pending_events`: one row per tap.
class PendingEvents extends Table {
  /// Local insert order, so taps are sent in the order they happened.
  IntColumn get id => integer().autoIncrement()();

  /// uuid v4 made at tap time. UNIQUE: queueing the same tap twice is a no-op,
  /// and the server stores results by this id, so a re-send is also harmless.
  TextColumn get eventId => text().unique()();
  TextColumn get orderId => text()();
  TextColumn get action => text()(); // delivered | not_delivered
  TextColumn get reason => text().nullable()();
  TextColumn get photoLocalPath => text().nullable()();
  TextColumn get photoUrl => text().nullable()();

  /// Upload attempts Cloudinary refused (not counting "no network").
  IntColumn get photoFailures => integer().withDefault(const Constant(0))();
  RealColumn get lat => real().nullable()();
  RealColumn get lng => real().nullable()();
  IntColumn get gpsTimeMs => integer().nullable()();
  IntColumn get elapsedMs => integer()();
  IntColumn get bootCount => integer()();
  TextColumn get anchorJson => text()();
  TextColumn get state => text()();

  /// Bottles the rider collected back at this stop (only meaningful when
  /// action == delivered; addition, for bottle-return tracking).
  IntColumn get bottlesReturned => integer().withDefault(const Constant(0))();

  /// Server answer (done / rejected): outcome, order status and reason code.
  TextColumn get outcome => text().nullable()();
  TextColumn get orderStatus => text().nullable()();
  TextColumn get why => text().nullable()();

  /// Last transient failure, shown in the sync queue ("No connection").
  TextColumn get lastError => text().nullable()();
}

@DriftDatabase(tables: [Stops, Shifts, PendingEvents])
class RiderDb extends _$RiderDb {
  RiderDb(super.executor);

  /// The on-device database file.
  factory RiderDb.open() => RiderDb(driftDatabase(name: 'rider'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.addColumn(pendingEvents, pendingEvents.bottlesReturned);
    },
  );

  // ---------- shift ----------

  Future<void> saveShift({required String riderId, required String date, required String anchorJson, required String lockout}) =>
      into(shifts).insertOnConflictUpdate(
        ShiftsCompanion.insert(id: const Value(1), riderId: riderId, date: date, anchorJson: anchorJson, lockout: lockout),
      );

  Future<Shift?> currentShift() => (select(shifts)..where((s) => s.id.equals(1))).getSingleOrNull();

  Stream<Shift?> watchShift() => (select(shifts)..where((s) => s.id.equals(1))).watchSingleOrNull();

  // ---------- stops ----------

  /// Replaces the cached route for [date] with what the server returned.
  Future<void> replaceStops(String date, List<StopsCompanion> rows) => transaction(() async {
    await (delete(stops)..where((s) => s.date.equals(date))).go();
    await batch((b) => b.insertAll(stops, rows));
  });

  Stream<List<Stop>> watchStops(String date) =>
      (select(stops)
            ..where((s) => s.date.equals(date))
            ..orderBy([(s) => OrderingTerm.asc(s.stopSeq)]))
          .watch();

  // ---------- events ----------

  /// Writes a tap. A second insert with the same eventId is ignored.
  Future<void> queueEvent(PendingEventsCompanion event) => into(pendingEvents).insert(event, mode: InsertMode.insertOrIgnore);

  /// GPS arrived (or gave up: all nulls): the event may now be sent.
  Future<void> finishLocating(String eventId, {double? lat, double? lng, int? gpsTimeMs}) =>
      (update(pendingEvents)..where((e) => e.eventId.equals(eventId) & e.state.equals(EventState.locating))).write(
        PendingEventsCompanion(lat: Value(lat), lng: Value(lng), gpsTimeMs: Value(gpsTimeMs), state: const Value(EventState.pending)),
      );

  /// After an app kill mid-GPS, don't leave events stuck: send them without GPS.
  Future<void> releaseStuckLocating() => (update(
    pendingEvents,
  )..where((e) => e.state.equals(EventState.locating))).write(const PendingEventsCompanion(state: Value(EventState.pending)));

  /// Events the sync engine should send, oldest tap first.
  Future<List<PendingEvent>> eventsToSync() =>
      (select(pendingEvents)
            ..where((e) => e.state.equals(EventState.pending))
            ..orderBy([(e) => OrderingTerm.asc(e.id)]))
          .get();

  Future<void> setPhotoUrl(String eventId, String url) =>
      (update(pendingEvents)..where((e) => e.eventId.equals(eventId))).write(PendingEventsCompanion(photoUrl: Value(url)));

  Future<void> recordPhotoFailure(PendingEvent e, String error) => (update(pendingEvents)..where((r) => r.eventId.equals(e.eventId))).write(
    PendingEventsCompanion(photoFailures: Value(e.photoFailures + 1), lastError: Value(error)),
  );

  Future<void> recordError(String eventId, String error) =>
      (update(pendingEvents)..where((e) => e.eventId.equals(eventId))).write(PendingEventsCompanion(lastError: Value(error)));

  /// Stores the server's answer, and the order status it reported on the
  /// cached stop, in one transaction.
  Future<void> recordResult({
    required String eventId,
    required String orderId,
    required String state,
    String? outcome,
    String? orderStatus,
    String? why,
  }) => transaction(() async {
    await (update(pendingEvents)..where((e) => e.eventId.equals(eventId))).write(
      PendingEventsCompanion(
        state: Value(state),
        outcome: Value(outcome),
        orderStatus: Value(orderStatus),
        why: Value(why),
        lastError: const Value(null),
      ),
    );
    if (orderStatus != null) {
      await (update(stops)..where((s) => s.orderId.equals(orderId))).write(StopsCompanion(serverStatus: Value(orderStatus)));
    }
  });

  /// "N waiting to sync": tapped but not yet answered by the server.
  Stream<int> watchWaitingCount() {
    final count = pendingEvents.id.count();
    final query = selectOnly(pendingEvents)
      ..addColumns([count])
      ..where(pendingEvents.state.isIn([EventState.locating, EventState.pending]));
    return query.map((row) => row.read(count) ?? 0).watchSingle();
  }

  Stream<List<PendingEvent>> watchEvents() => (select(pendingEvents)..orderBy([(e) => OrderingTerm.desc(e.id)])).watch();
}
