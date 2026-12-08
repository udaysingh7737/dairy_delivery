import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rider_app/core/db/rider_db.dart';
import 'package:rider_app/features/sync/data/sync_api.dart';
import 'package:rider_app/features/sync/data/sync_engine.dart';
import 'package:shared/shared.dart';

/// Fake server. `failNext` makes the next submit throw like a dead network.
class FakeApi implements SyncApi {
  final List<List<DeliveryEventRequest>> calls = [];
  int failNext = 0;
  Completer<void>? gate; // when set, submit waits on it (to test overlap)
  Object? photoError;
  int photoUploads = 0;

  List<String> get sentIds => [for (final c in calls) ...c.map((e) => e.eventId)];

  @override
  Future<List<DeliveryEventResult>> submit(List<DeliveryEventRequest> events) async {
    if (gate != null) await gate!.future;
    calls.add(events);
    if (failNext > 0) {
      failNext--;
      throw const SocketException('Network is unreachable');
    }
    return [
      for (final e in events)
        e.orderId == 'not_mine'
            ? DeliveryEventResult(eventId: e.eventId, status: 'ok', outcome: 'rejected', why: 'not_your_order')
            : DeliveryEventResult(eventId: e.eventId, status: 'ok', outcome: e.action, orderStatus: e.action),
    ];
  }

  @override
  Future<String> uploadPhoto({required String eventId, required String orderId, required String filePath}) async {
    photoUploads++;
    final error = photoError;
    if (error != null) throw error;
    return 'https://res.cloudinary.com/demo/dairy/proof/$eventId.jpg';
  }
}

final _anchor = jsonEncode(
  const SyncAnchor(serverTimeMs: 1, riderId: 'rider_a', date: '2026-12-08', elapsedMs: 1, bootCount: 1, sig: 'x').toMap(),
);

PendingEventsCompanion _tap(String eventId, {String orderId = '2026-12-08_cust_1', String? photo}) => PendingEventsCompanion.insert(
  eventId: eventId,
  orderId: orderId,
  action: 'delivered',
  photoLocalPath: Value(photo),
  elapsedMs: 1000,
  bootCount: 1,
  anchorJson: _anchor,
  state: EventState.pending,
);

void main() {
  late RiderDb db;
  late FakeApi api;
  late SyncEngine engine;

  setUp(() {
    db = RiderDb(NativeDatabase.memory());
    api = FakeApi();
    engine = SyncEngine(db: db, api: api);
  });
  tearDown(() => db.close());

  Future<PendingEvent> row(String eventId) => (db.select(db.pendingEvents)..where((e) => e.eventId.equals(eventId))).getSingle();

  test('an event queued twice is stored once and sent once', () async {
    await db.queueEvent(_tap('ev-1'));
    await db.queueEvent(_tap('ev-1')); // e.g. a double tap replayed

    expect(await db.select(db.pendingEvents).get(), hasLength(1));

    await engine.syncOnce();
    await engine.syncOnce(); // nothing left to send

    expect(api.sentIds, ['ev-1']);
    expect((await row('ev-1')).state, EventState.done);
  });

  test('network failure keeps the event; the next round sends the SAME eventId', () async {
    await db.queueEvent(_tap('ev-1'));
    api.failNext = 1;

    final first = await engine.syncOnce();
    expect(first.error, isNotNull);
    expect(first.waiting, 1);
    final kept = await row('ev-1');
    expect(kept.state, EventState.pending);
    expect(kept.lastError, isNotNull);

    final second = await engine.syncOnce();
    expect(second.sent, 1);
    expect(second.waiting, 0);
    final done = await row('ev-1');
    expect(done.state, EventState.done);
    expect(done.outcome, 'delivered');
    expect(done.lastError, isNull);

    // Same id both times: the server's delivery_events/{eventId} makes the retry safe.
    expect(api.sentIds, ['ev-1', 'ev-1']);
  });

  test('a server rejection is kept as rejected, not retried', () async {
    await db.queueEvent(_tap('ev-1', orderId: 'not_mine'));

    final report = await engine.syncOnce();
    expect(report.rejected, 1);
    final r = await row('ev-1');
    expect(r.state, EventState.rejected);
    expect(r.why, 'not_your_order');

    await engine.syncOnce();
    expect(api.calls, hasLength(1));
  });

  test('overlapping sync rounds send once', () async {
    await db.queueEvent(_tap('ev-1'));
    api.gate = Completer<void>();

    final a = engine.syncOnce();
    final b = engine.syncOnce(); // e.g. timer fires while network-change sync runs
    api.gate!.complete();
    await Future.wait([a, b]);

    expect(api.sentIds, ['ev-1']);
  });

  test('photo: offline waits, then is uploaded and sent as photoUrl', () async {
    await db.queueEvent(_tap('ev-1', photo: '/proofs/ev-1.jpg'));
    api.photoError = const SocketException('offline');

    await engine.syncOnce();
    expect(api.calls, isEmpty, reason: 'event waits for its photo while offline');
    expect((await row('ev-1')).photoFailures, 0, reason: 'offline is not a photo failure');

    api.photoError = null;
    await engine.syncOnce();
    expect(api.calls.single.single.photoUrl, contains('ev-1'));
    expect((await row('ev-1')).state, EventState.done);
  });

  test('photo: refused 3 times -> event sent anyway without a photo', () async {
    await db.queueEvent(_tap('ev-1', photo: '/proofs/ev-1.jpg'));
    api.photoError = const PhotoRejected('Photo upload refused (400)');

    await engine.syncOnce();
    await engine.syncOnce();
    expect(api.calls, isEmpty);

    await engine.syncOnce(); // 3rd refusal: give up on the photo
    expect(api.photoUploads, SyncEngine.maxPhotoFailures);
    expect(api.calls.single.single.photoUrl, isNull);
    expect((await row('ev-1')).state, EventState.done);
  });
}
