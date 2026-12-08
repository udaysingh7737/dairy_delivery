import 'package:flutter/services.dart';

/// Stable device id from Android (see MainActivity.kt, channel `dairy/device`).
/// Sent with registerCustomer so the server can enforce "one intro offer per device".
class DeviceId {
  static const _channel = MethodChannel('dairy/device');

  Future<String?> get() async {
    try {
      return await _channel.invokeMethod<String>('getDeviceId');
    } on PlatformException {
      return null; // the server simply skips the device check
    } on MissingPluginException {
      return null;
    }
  }
}
