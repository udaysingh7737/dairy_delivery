import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared/shared.dart';

/// Everything the sync engine needs from the outside world. An interface so
/// the engine can be tested with a fake that fails and then succeeds.
abstract interface class SyncApi {
  /// Sends a batch of queued taps; one result per event.
  Future<List<DeliveryEventResult>> submit(List<DeliveryEventRequest> events);

  /// Uploads the proof photo and returns its https URL.
  /// Throws [PhotoRejected] when retrying the same upload won't help.
  Future<String> uploadPhoto({required String eventId, required String orderId, required String filePath});
}

/// Cloudinary (or our signature handler) refused the photo, or the file is
/// gone. Not a network problem, so the engine counts it and eventually sends
/// the event without a photo.
class PhotoRejected implements Exception {
  const PhotoRejected(this.message);
  final String message;

  @override
  String toString() => message;
}

/// The real thing: the `api` Edge Function + a signed Cloudinary upload.
class SupabaseSyncApi implements SyncApi {
  SupabaseSyncApi(this._functions, {http.Client? httpClient}) : _http = httpClient ?? http.Client();

  final FunctionsClient _functions;
  final http.Client _http;

  @override
  Future<List<DeliveryEventResult>> submit(List<DeliveryEventRequest> events) => _functions.submitDeliveryEvents(events);

  @override
  Future<String> uploadPhoto({required String eventId, required String orderId, required String filePath}) async {
    final file = File(filePath);
    if (!file.existsSync()) throw const PhotoRejected('Photo file is missing on the phone');

    // A fresh signature every time: Cloudinary refuses signatures older than 1 h,
    // and an offline photo may wait longer than that.
    // public_id = eventId, so a retry overwrites the same image (no duplicates).
    final sig = await _functions.getUploadSignature(kind: 'proof', refId: eventId, orderId: orderId);

    final request = http.MultipartRequest('POST', sig.uploadUrl)
      ..fields.addAll(sig.formFields)
      ..files.add(await http.MultipartFile.fromPath('file', filePath));
    final response = await http.Response.fromStream(await _http.send(request));

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      return body['secure_url'] as String;
    }
    // 4xx: our request is wrong (bad signature, bad file) — retrying the same
    // upload won't fix it. 5xx: Cloudinary trouble — treat like no network.
    if (response.statusCode >= 400 && response.statusCode < 500) {
      throw PhotoRejected('Photo upload refused (${response.statusCode})');
    }
    throw HttpException('Cloudinary ${response.statusCode}');
  }
}
