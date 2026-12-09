import 'models/map_utils.dart';
import 'supabase/config.dart';

/// Result of any change that goes through the cutoff rule.
/// [moved] is true when the requested date was locked and the change was
/// pushed to [effectiveFrom] — the app must tell the customer.
class EffectiveResult {
  const EffectiveResult({required this.effectiveFrom, this.moved = false, this.effectiveTo});

  final String effectiveFrom;
  final bool moved;
  final String? effectiveTo;

  factory EffectiveResult.fromMap(Map<String, dynamic> map) => EffectiveResult(
        effectiveFrom: asString(map['effectiveFrom']),
        moved: asBool(map['moved']),
        effectiveTo: asStringOrNull(map['effectiveTo']),
      );
}

class CreatedSubscription {
  const CreatedSubscription({required this.subscriptionId, required this.effectiveFrom, required this.moved, required this.introApplied});

  final String subscriptionId;
  final String effectiveFrom;
  final bool moved;
  final bool introApplied;

  factory CreatedSubscription.fromMap(Map<String, dynamic> map) => CreatedSubscription(
        subscriptionId: asString(map['subscriptionId']),
        effectiveFrom: asString(map['effectiveFrom']),
        moved: asBool(map['moved']),
        introApplied: asBool(map['introApplied']),
      );
}

/// From createRechargeOrder: everything checkout needs, and the bonus to show BEFORE paying.
class RechargeOrder {
  const RechargeOrder({required this.rzpOrderId, required this.keyId, required this.amountPaise, required this.bonusPaise, this.offerTitle});

  final String rzpOrderId;
  final String keyId; // public Razorpay key id; the secret stays on the server
  final int amountPaise;
  final int bonusPaise;
  final String? offerTitle;

  factory RechargeOrder.fromMap(Map<String, dynamic> map) => RechargeOrder(
        rzpOrderId: asString(map['rzpOrderId']),
        keyId: asString(map['keyId']),
        amountPaise: asInt(map['amountPaise']),
        bonusPaise: asInt(map['bonusPaise']),
        offerTitle: asStringOrNull(map['offerTitle']),
      );
}

/// From createPaytmOrder: Paytm's equivalent of [RechargeOrder].
class PaytmOrder {
  const PaytmOrder({required this.paytmOrderId, required this.mid, required this.txnToken, required this.amountPaise, required this.bonusPaise, this.offerTitle});

  final String paytmOrderId;
  final String mid; // public Paytm merchant id; the merchant key stays on the server
  final String txnToken;
  final int amountPaise;
  final int bonusPaise;
  final String? offerTitle;

  factory PaytmOrder.fromMap(Map<String, dynamic> map) => PaytmOrder(
        paytmOrderId: asString(map['paytmOrderId']),
        mid: asString(map['mid']),
        txnToken: asString(map['txnToken']),
        amountPaise: asInt(map['amountPaise']),
        bonusPaise: asInt(map['bonusPaise']),
        offerTitle: asStringOrNull(map['offerTitle']),
      );
}

class RechargeResult {
  const RechargeResult({required this.balancePaise, required this.creditedPaise, required this.bonusPaise, required this.alreadyCredited});

  final int balancePaise;
  final int creditedPaise;
  final int bonusPaise;
  final bool alreadyCredited;

  factory RechargeResult.fromMap(Map<String, dynamic> map) => RechargeResult(
        balancePaise: asInt(map['balancePaise']),
        creditedPaise: asInt(map['creditedPaise']),
        bonusPaise: asInt(map['bonusPaise']),
        alreadyCredited: asBool(map['alreadyCredited']),
      );
}

/// Signed server-time anchor for offline delivery marking (see supabase/functions/_shared/domain/lockout.ts).
/// The rider app stores [toMap] as anchorJson on each queued tap and sends it back unchanged.
class SyncAnchor {
  const SyncAnchor({required this.serverTimeMs, required this.riderId, required this.date, required this.elapsedMs, required this.bootCount, required this.sig});

  final int serverTimeMs;
  final String riderId;
  final String date;
  final int elapsedMs;
  final int bootCount;
  final String sig;

  factory SyncAnchor.fromMap(Map<String, dynamic> map) => SyncAnchor(
        serverTimeMs: asInt(map['serverTimeMs']),
        riderId: asString(map['riderId']),
        date: asString(map['date']),
        elapsedMs: asInt(map['elapsedMs']),
        bootCount: asInt(map['bootCount']),
        sig: asString(map['sig']),
      );

  Map<String, dynamic> toMap() => {
        'serverTimeMs': serverTimeMs,
        'riderId': riderId,
        'date': date,
        'elapsedMs': elapsedMs,
        'bootCount': bootCount,
        'sig': sig,
      };
}

/// One queued rider tap, as sent to submitDeliveryEvents.
class DeliveryEventRequest {
  const DeliveryEventRequest({
    required this.eventId,
    required this.orderId,
    required this.action,
    this.reason,
    this.photoUrl,
    this.lat,
    this.lng,
    this.gpsTimeMs,
    required this.elapsedMs,
    required this.bootCount,
    required this.anchor,
    this.bottlesReturned = 0,
  });

  final String eventId; // uuid v4 created at tap time
  final String orderId;
  final String action; // 'delivered' | 'not_delivered'
  final String? reason;
  final String? photoUrl;
  final double? lat;
  final double? lng;
  final int? gpsTimeMs;
  final int elapsedMs;
  final int bootCount;
  final Map<String, dynamic>? anchor;
  final int bottlesReturned; // addition: only meaningful when action == delivered

  Map<String, dynamic> toMap() => {
        'eventId': eventId,
        'orderId': orderId,
        'action': action,
        'reason': reason,
        'photoUrl': photoUrl,
        'lat': lat,
        'lng': lng,
        'gpsTimeMs': gpsTimeMs,
        'elapsedMs': elapsedMs,
        'bootCount': bootCount,
        'anchor': anchor,
        'bottlesReturned': bottlesReturned,
      };
}

/// Per-event result. Mark the queued row done when [isFinal] (ok or duplicate); retry on 'error'.
class DeliveryEventResult {
  const DeliveryEventResult({required this.eventId, required this.status, this.outcome, this.orderStatus, this.why, this.chargedPaise});

  final String eventId;
  final String status; // 'ok' | 'duplicate' | 'error'
  final String? outcome; // 'delivered' | 'not_delivered' | 'needs_review' | 'ignored' | 'rejected'
  final String? orderStatus;
  final String? why;
  final int? chargedPaise;

  bool get isFinal => status == 'ok' || status == 'duplicate';

  factory DeliveryEventResult.fromMap(Map<String, dynamic> map) => DeliveryEventResult(
        eventId: asString(map['eventId']),
        status: asString(map['status']),
        outcome: asStringOrNull(map['outcome']),
        orderStatus: asStringOrNull(map['orderStatus']),
        why: asStringOrNull(map['why']),
        chargedPaise: asIntOrNull(map['chargedPaise']),
      );
}

/// Signed Cloudinary upload params. POST multipart to [uploadUrl] with
/// file, api_key, timestamp, signature, folder, public_id.
class UploadSignature {
  const UploadSignature({required this.cloudName, required this.apiKey, required this.timestamp, required this.signature, required this.folder, required this.publicId});

  final String cloudName;
  final String apiKey;
  final int timestamp;
  final String signature;
  final String folder;
  final String publicId;

  Uri get uploadUrl => Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');

  /// Form fields for the multipart request (everything except the file).
  Map<String, String> get formFields => {
        'api_key': apiKey,
        'timestamp': '$timestamp',
        'signature': signature,
        'folder': folder,
        'public_id': publicId,
      };

  factory UploadSignature.fromMap(Map<String, dynamic> map) => UploadSignature(
        cloudName: asString(map['cloudName']),
        apiKey: asString(map['apiKey']),
        timestamp: asInt(map['timestamp']),
        signature: asString(map['signature']),
        folder: asString(map['folder']),
        publicId: asString(map['publicId']),
      );
}

/// Typed wrapper around every backend call. Apps never write business data
/// directly; they call these (Edge Function `api`, one route per name) and then
/// listen to the database for the result.
class FunctionsClient {
  Future<Map<String, dynamic>> _call(String name, [Map<String, dynamic> data = const {}]) async {
    // The Supabase client attaches the signed-in user's token; `api` checks it.
    // A non-2xx answer throws a FunctionException carrying {error: {code, message}}.
    final response = await supa.functions.invoke('api/$name', body: data);
    return asMap(response.data);
  }

  // ---------------------------------------------------------------- customer

  /// Returns whether the session must be refreshed (the new `customer` role is in a new token).
  Future<bool> registerCustomer({
    required String name,
    required String addressText,
    double? lat,
    double? lng,
    String instructions = '',
    String? deviceId,
  }) async {
    final r = await _call('registerCustomer', {
      'name': name,
      'addressText': addressText,
      'lat': lat,
      'lng': lng,
      'instructions': instructions,
      'deviceId': deviceId,
    });
    return asBool(r['refreshToken']);
  }

  /// [freqType]: 'daily' | 'alternate' | 'weekdays'; [days] 1=Mon..7=Sun for weekdays.
  Future<CreatedSubscription> createSubscription({
    required String productId,
    required int qty,
    required String freqType,
    List<int> days = const [],
    required String startDate,
  }) async =>
      CreatedSubscription.fromMap(await _call('createSubscription', {
        'productId': productId,
        'qty': qty,
        'freqType': freqType,
        'days': days,
        'startDate': startDate,
      }));

  Future<EffectiveResult> skipDate({required String subscriptionId, required String date}) async =>
      EffectiveResult.fromMap(await _call('changeSubscription', {'subscriptionId': subscriptionId, 'action': 'skip', 'date': date}));

  Future<EffectiveResult> pause({required String subscriptionId, required String from, required String to}) async =>
      EffectiveResult.fromMap(await _call('changeSubscription', {'subscriptionId': subscriptionId, 'action': 'pause', 'from': from, 'to': to}));

  /// [from] defaults (server-side) to the first editable date.
  Future<EffectiveResult> changeQty({required String subscriptionId, required int qty, String? from}) async => EffectiveResult.fromMap(
      await _call('changeSubscription', {'subscriptionId': subscriptionId, 'action': 'qty', 'qty': qty, 'from': ?from}));

  Future<EffectiveResult> cancelSubscription({required String subscriptionId}) async =>
      EffectiveResult.fromMap(await _call('changeSubscription', {'subscriptionId': subscriptionId, 'action': 'cancel'}));

  Future<EffectiveResult> addOnTomorrow({required String productId, required int qty}) async =>
      EffectiveResult.fromMap(await _call('addOnTomorrow', {'productId': productId, 'qty': qty}));

  Future<RechargeOrder> createRechargeOrder({required int amountPaise}) async =>
      RechargeOrder.fromMap(await _call('createRechargeOrder', {'amountPaise': amountPaise}));

  Future<RechargeResult> verifyPayment({required String rzpOrderId, required String rzpPaymentId, required String signature}) async =>
      RechargeResult.fromMap(await _call('verifyPayment', {'rzpOrderId': rzpOrderId, 'rzpPaymentId': rzpPaymentId, 'signature': signature}));

  /// DEMO: credits the wallet without any payment gateway (server flag DEMO_PAYMENTS).
  Future<RechargeResult> demoRecharge({required int amountPaise}) async =>
      RechargeResult.fromMap(await _call('demoRecharge', {'amountPaise': amountPaise}));

  Future<PaytmOrder> createPaytmOrder({required int amountPaise}) async =>
      PaytmOrder.fromMap(await _call('createPaytmOrder', {'amountPaise': amountPaise}));

  Future<RechargeResult> verifyPaytmPayment({required String paytmOrderId, required String paytmTxnId, required String checksum, required Map<String, String> params}) async =>
      RechargeResult.fromMap(await _call('verifyPaytmPayment', {'paytmOrderId': paytmOrderId, 'paytmTxnId': paytmTxnId, 'checksum': checksum, 'params': params}));

  /// Raises (or edits, while still open) a complaint on one of the customer's own orders.
  Future<void> raiseComplaint({required String orderId, required String description, String? photoUrl}) =>
      _call('raiseComplaint', {'orderId': orderId, 'description': description, 'photoUrl': ?photoUrl});

  // ---------------------------------------------------------------- rider

  Future<SyncAnchor> getSyncAnchor({required int elapsedMs, required int bootCount}) async =>
      SyncAnchor.fromMap(await _call('getSyncAnchor', {'elapsedMs': elapsedMs, 'bootCount': bootCount}));

  Future<List<DeliveryEventResult>> submitDeliveryEvents(List<DeliveryEventRequest> events) async {
    final r = await _call('submitDeliveryEvents', {'events': events.map((e) => e.toMap()).toList()});
    return asMapList(r['results']).map(DeliveryEventResult.fromMap).toList();
  }

  /// Reorders the rider's own stops for [date] (today, in practice). [orderIds]
  /// must be exactly that day's stops on the rider's route, each once, in the new order.
  Future<void> riderReorderStops({required String date, required List<String> orderIds}) =>
      _call('riderReorderStops', {'date': date, 'orderIds': orderIds});

  // ---------------------------------------------------------------- photos

  /// Rider proof: [refId] = eventId, [orderId] required. Customer complaint: [refId] = orderId.
  Future<UploadSignature> getUploadSignature({required String kind, required String refId, String? orderId}) async =>
      UploadSignature.fromMap(await _call('getUploadSignature', {'kind': kind, 'refId': refId, 'orderId': ?orderId}));

  // ---------------------------------------------------------------- admin

  Future<String> adminUpsertProduct({
    String? id,
    required String name,
    required String unit,
    required int pricePaise,
    bool active = true,
    bool returnableBottle = false,
    int sortOrder = 0,
  }) async {
    final r = await _call('adminUpsertProduct', {
      'id': ?id,
      'name': name,
      'unit': unit,
      'pricePaise': pricePaise,
      'active': active,
      'returnableBottle': returnableBottle,
      'sortOrder': sortOrder,
    });
    return asString(r['id']);
  }

  /// [amountPaise] is signed: positive credits, negative debits. [requestId] (uuid) makes retries safe.
  Future<int> adminWalletAdjust({
    required String uid,
    required int amountPaise,
    required String reason,
    required String requestId,
    String kind = 'manual',
  }) async {
    final r = await _call('adminWalletAdjust', {'uid': uid, 'amountPaise': amountPaise, 'reason': reason, 'requestId': requestId, 'kind': kind});
    return asInt(r['balancePaise']);
  }

  Future<String> adminCreateRider({required String name, required String phone, String? routeId, String? routeName}) async {
    final r = await _call('adminCreateRider', {'name': name, 'phone': phone, 'routeId': ?routeId, 'routeName': ?routeName});
    return asString(r['uid']);
  }

  /// Edits an existing rider's name/phone (repoints the same account; see adminUpdateRider.ts).
  Future<void> adminUpdateRider({required String uid, required String name, required String phone}) =>
      _call('adminUpdateRider', {'uid': uid, 'name': name, 'phone': phone});

  Future<void> adminAssignCustomer({required String uid, required String routeId, required int stopSeq}) =>
      _call('adminAssignCustomer', {'uid': uid, 'routeId': routeId, 'stopSeq': stopSeq});

  Future<String> adminUpsertOffer({
    String? id,
    required String type,
    required String title,
    required Map<String, int> params,
    required String startDate,
    required String endDate,
    bool? newCustomersOnly,
    int perCustomerLimit = 0,
    bool active = true,
  }) async {
    final r = await _call('adminUpsertOffer', {
      'id': ?id,
      'type': type,
      'title': title,
      'params': params,
      'startDate': startDate,
      'endDate': endDate,
      'newCustomersOnly': ?newCustomersOnly,
      'perCustomerLimit': perCustomerLimit,
      'active': active,
    });
    return asString(r['id']);
  }

  Future<void> adminUpdateSettings({required String cutoff, required String lockout, required String windowStart, required int lowBalanceDays}) =>
      _call('adminUpdateSettings', {'cutoff': cutoff, 'lockout': lockout, 'windowStart': windowStart, 'lowBalanceDays': lowBalanceDays});

  /// [decision]: 'delivered' (charges) | 'not_delivered' (needs [reason]).
  Future<void> adminResolveReview({required String orderId, required String decision, String? reason, required String note}) =>
      _call('adminResolveReview', {'orderId': orderId, 'decision': decision, 'reason': ?reason, 'note': note});

  /// Resolves an open complaint. [refundPaise] of 0 resolves with no wallet movement.
  Future<int?> adminResolveComplaint({required String orderId, int refundPaise = 0, required String resolutionNote}) async {
    final r = await _call('adminResolveComplaint', {'orderId': orderId, 'refundPaise': refundPaise, 'resolutionNote': resolutionNote});
    return asIntOrNull(r['balancePaise']);
  }
}
