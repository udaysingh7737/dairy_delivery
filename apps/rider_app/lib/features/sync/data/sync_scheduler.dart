import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';

import '../../delivery/data/delivery_recorder.dart';
import 'sync_engine.dart';

/// Decides WHEN to sync. The engine decides how.
/// Triggers: a new tap is ready, the network comes back, the app is brought
/// back to the front, and every 30 s as a safety net (connectivity events
/// are not always delivered, e.g. Wi-Fi with no internet).
class SyncScheduler {
  SyncScheduler({required SyncEngine engine, required DeliveryRecorder recorder, Connectivity? connectivity})
    : _engine = engine,
      _recorder = recorder,
      _connectivity = connectivity ?? Connectivity();

  final SyncEngine _engine;
  final DeliveryRecorder _recorder;
  final Connectivity _connectivity;

  static const interval = Duration(seconds: 30);

  final _reports = StreamController<SyncReport>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _network;
  AppLifecycleListener? _lifecycle;
  Timer? _timer;

  /// Every finished round, so the app can refresh the route and show rejections.
  Stream<SyncReport> get reports => _reports.stream;

  void start() {
    if (_timer != null) return; // already running
    _recorder.onEventReady = syncNow;
    _network = _connectivity.onConnectivityChanged.listen((result) {
      if (!result.contains(ConnectivityResult.none)) syncNow();
    });
    _lifecycle = AppLifecycleListener(onResume: syncNow);
    _timer = Timer.periodic(interval, (_) => syncNow());
    syncNow(); // anything left over from last time (app killed while offline)
  }

  void stop() {
    _recorder.onEventReady = null;
    _network?.cancel();
    _lifecycle?.dispose();
    _timer?.cancel();
    _network = null;
    _lifecycle = null;
    _timer = null;
  }

  Future<SyncReport> syncNow() async {
    final report = await _engine.syncOnce();
    _reports.add(report);
    return report;
  }
}
