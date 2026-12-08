import '../../../core/db/rider_db.dart';

/// What the rider sees for one stop: the server status, unless the rider has
/// tapped something that isn't synced yet — then the tap wins, so the UI
/// updates immediately even with no signal.
class StopView {
  const StopView({required this.stop, required this.status, this.reason, this.waitingToSync = false, this.lastEvent});

  final Stop stop;
  final String status; // an OrderStatus value
  final String? reason;
  final bool waitingToSync;
  final PendingEvent? lastEvent;
}

/// [events] must be newest first (RiderDb.watchEvents).
List<StopView> buildStopViews(List<Stop> stops, List<PendingEvent> events) {
  final latest = <String, PendingEvent>{};
  for (final e in events) {
    if (e.state == EventState.rejected) continue; // a refused tap changes nothing
    latest.putIfAbsent(e.orderId, () => e);
  }
  return [
    for (final stop in stops)
      if (latest[stop.orderId] case final e? when e.state == EventState.locating || e.state == EventState.pending)
        StopView(stop: stop, status: e.action, reason: e.reason, waitingToSync: true, lastEvent: e)
      else
        StopView(stop: stop, status: stop.serverStatus, reason: stop.reason, lastEvent: latest[stop.orderId]),
  ];
}
