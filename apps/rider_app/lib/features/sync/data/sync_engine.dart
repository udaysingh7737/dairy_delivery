import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:shared/shared.dart';

import '../../../core/db/rider_db.dart';
import 'sync_api.dart';

/// What one sync round did, for the UI.
class SyncReport {
  const SyncReport({this.sent = 0, this.rejected = 0, this.needsReview = 0, this.waiting = 0, this.error});

  /// Events the server answered for good (ok / duplicate).
  final int sent;
  final int rejected;
  final int needsReview;

  /// Events still queued after this round.
  final int waiting;

  /// Why the round stopped early (e.g. "You are offline"), if it did.
  final String? error;
}

/// Sends queued taps to the server. Safe to call any time, as often as you
/// like: every event carries its own eventId and the server stores its result
/// under `delivery_events/{eventId}`, so a re-send can never charge twice.
/// Rows are only marked done once the server has answered for that event.
class SyncEngine {
  SyncEngine({required RiderDb db, required SyncApi api}) : _db = db, _api = api;

  final RiderDb _db;
  final SyncApi _api;

  /// After this many refused uploads the event is sent without a photo:
  /// GPS + time are the evidence, and the delivery must not wait forever.
  static const maxPhotoFailures = 3;

  /// The callable accepts at most 50 events per call.
  static const batchSize = 50;

  Future<SyncReport>? _running;

  /// One sync round. If a round is already running, waits for it instead of
  /// starting a second one (two rounds could upload the same photo twice).
  Future<SyncReport> syncOnce() => _running ??= _sync().whenComplete(() => _running = null);

  Future<SyncReport> _sync() async {
    final queued = await _db.eventsToSync();
    if (queued.isEmpty) return const SyncReport();

    final ready = <PendingEvent>[];
    String? error;
    for (final event in queued) {
      final withPhoto = await _attachPhoto(event);
      if (withPhoto == null) {
        error ??= 'Photo upload waiting for a connection';
      } else {
        ready.add(withPhoto);
      }
    }

    var sent = 0, rejected = 0, needsReview = 0;
    for (var i = 0; i < ready.length; i += batchSize) {
      final batch = ready.sublist(i, i + batchSize > ready.length ? ready.length : i + batchSize);
      final List<DeliveryEventResult> results;
      try {
        results = await _api.submit(batch.map(_toRequest).toList());
      } catch (e) {
        // Offline, timeout, server down: keep every row exactly as it is and
        // try again next round. Nothing was lost, and a half-processed batch
        // is fine because the server de-duplicates by eventId.
        error = isTransientError(e) ? 'No connection — will retry automatically' : friendlyError(e);
        for (final event in batch) {
          await _db.recordError(event.eventId, error);
        }
        break;
      }

      final byId = {for (final r in results) r.eventId: r};
      for (final event in batch) {
        final result = byId[event.eventId];
        if (result == null || !result.isFinal) {
          // status 'error' for this one event: keep it queued.
          await _db.recordError(event.eventId, 'Server could not process it (${result?.why ?? 'no answer'}) — will retry');
          continue;
        }
        final isRejected = result.outcome == 'rejected';
        await _db.recordResult(
          eventId: event.eventId,
          orderId: event.orderId,
          state: isRejected ? EventState.rejected : EventState.done,
          outcome: result.outcome,
          orderStatus: result.orderStatus,
          why: result.why,
        );
        sent++;
        if (isRejected) rejected++;
        if (result.outcome == 'needs_review') needsReview++;
      }
    }

    final waiting = (await _db.eventsToSync()).length;
    return SyncReport(sent: sent, rejected: rejected, needsReview: needsReview, waiting: waiting, error: error);
  }

  /// Returns the event ready to send (with photoUrl if it has one), or null
  /// if its photo should be retried next round first.
  Future<PendingEvent?> _attachPhoto(PendingEvent event) async {
    final path = event.photoLocalPath;
    if (path == null || event.photoUrl != null) return event;
    if (event.photoFailures >= maxPhotoFailures) return event; // gave up on the photo

    try {
      final url = await _api.uploadPhoto(eventId: event.eventId, orderId: event.orderId, filePath: path);
      await _db.setPhotoUrl(event.eventId, url);
      return event.copyWith(photoUrl: Value(url));
    } on PhotoRejected catch (e) {
      await _db.recordPhotoFailure(event, e.message);
      // Out of attempts: send now with GPS + time only.
      return event.photoFailures + 1 >= maxPhotoFailures ? event : null;
    } catch (e) {
      // No network (or Cloudinary down): the photo is safe on the phone. Wait.
      await _db.recordError(event.eventId, 'Photo waiting for a connection');
      return null;
    }
  }

  DeliveryEventRequest _toRequest(PendingEvent e) => DeliveryEventRequest(
    eventId: e.eventId,
    orderId: e.orderId,
    action: e.action,
    reason: e.reason,
    photoUrl: e.photoUrl,
    lat: e.lat,
    lng: e.lng,
    gpsTimeMs: e.gpsTimeMs,
    elapsedMs: e.elapsedMs,
    bootCount: e.bootCount,
    // The anchor in force when the rider tapped, exactly as the server signed it.
    anchor: jsonDecode(e.anchorJson) as Map<String, dynamic>,
    bottlesReturned: e.bottlesReturned,
  );
}
