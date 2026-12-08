import 'package:flutter/services.dart';

/// One reading of the phone's tamper-proof clock (see MainActivity.kt).
class ClockReading {
  const ClockReading({required this.elapsedMs, required this.bootCount});

  /// ms since boot (Android SystemClock.elapsedRealtime). Changing the phone's
  /// date/time does not move it.
  final int elapsedMs;

  /// Settings.Global.BOOT_COUNT: tells us whether the phone rebooted.
  final int bootCount;
}

/// Reads the `dairy/clock` MethodChannel. Never use DateTime.now() for
/// delivery timing: the rider can change it.
class DeviceClock {
  const DeviceClock();

  static const _channel = MethodChannel('dairy/clock');

  Future<ClockReading> read() async {
    final map = await _channel.invokeMapMethod<String, Object?>('read');
    return ClockReading(elapsedMs: (map!['elapsedMs'] as num).toInt(), bootCount: (map['bootCount'] as num).toInt());
  }
}
