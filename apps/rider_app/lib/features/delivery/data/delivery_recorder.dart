import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';

import '../../../core/db/rider_db.dart';
import '../../../core/device_clock.dart';
import 'location_service.dart';

/// Turns a tap into a queued event. Offline-first: the event is in SQLite
/// before anything touches the network, so a dead zone, an app kill or a
/// flat battery can't lose a delivery.
class DeliveryRecorder {
  DeliveryRecorder({required RiderDb db, required DeviceClock clock, required LocationService location})
    : _db = db,
      _clock = clock,
      _location = location;

  final RiderDb _db;
  final DeviceClock _clock;
  final LocationService _location;

  /// Called when an event becomes ready to send (the sync engine listens).
  void Function()? onEventReady;

  /// Records the tap NOW and returns its eventId. GPS is attached in the
  /// background; until then the row is `locating` and is not sent.
  Future<String> record({
    required Stop stop,
    required Shift shift,
    required String action,
    String? reason,
    String? photoPath,
    int bottlesReturned = 0,
  }) async {
    // Clock first: this reading IS the time of the tap.
    final tap = await _clock.read();
    final eventId = const Uuid().v4();
    await _db.queueEvent(
      PendingEventsCompanion.insert(
        eventId: eventId,
        orderId: stop.orderId,
        action: action,
        reason: Value(reason),
        photoLocalPath: Value(photoPath),
        elapsedMs: tap.elapsedMs,
        bootCount: tap.bootCount,
        // The anchor in force at tap time travels with the event.
        anchorJson: shift.anchorJson,
        state: EventState.locating,
        bottlesReturned: Value(bottlesReturned),
      ),
    );
    unawaited(_attachGps(eventId));
    return eventId;
  }

  Future<void> _attachGps(String eventId) async {
    final fix = await _location.fix();
    await _db.finishLocating(eventId, lat: fix?.lat, lng: fix?.lng, gpsTimeMs: fix?.timeMs);
    onEventReady?.call();
  }
}
