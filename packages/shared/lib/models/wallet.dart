import 'map_utils.dart';

/// wallets/{uid}
class Wallet {
  const Wallet({required this.uid, required this.balancePaise, this.updatedAt});

  final String uid;
  final int balancePaise;
  final DateTime? updatedAt;

  factory Wallet.fromMap(String uid, Map<String, dynamic> map) =>
      Wallet(uid: uid, balancePaise: asInt(map['balancePaise']), updatedAt: asDateTime(map['updatedAt']));

  Map<String, dynamic> toMap() => {'balancePaise': balancePaise, 'updatedAt': toIso(updatedAt)};
}

/// wallet_txns/{id}. The id itself is the idempotency key, e.g. {orderId}_charge.
class WalletTxn {
  const WalletTxn({
    required this.id,
    required this.uid,
    required this.type,
    required this.kind,
    required this.amountPaise,
    required this.balanceAfter,
    this.ref = '',
    this.note = '',
    this.createdAt,
  });

  final String id;
  final String uid;
  final String type; // 'credit' | 'debit'
  final String kind; // 'recharge' | 'bonus' | 'delivery' | 'manual' | 'reward' | 'refund'
  final int amountPaise; // always positive; see [signedPaise]
  final int balanceAfter;
  final String ref;
  final String note;
  final DateTime? createdAt;

  bool get isCredit => type == 'credit';
  int get signedPaise => isCredit ? amountPaise : -amountPaise;

  factory WalletTxn.fromMap(String id, Map<String, dynamic> map) => WalletTxn(
        id: id,
        uid: asString(map['uid']),
        type: asString(map['type']),
        kind: asString(map['kind']),
        amountPaise: asInt(map['amountPaise']),
        balanceAfter: asInt(map['balanceAfter']),
        ref: asString(map['ref']),
        note: asString(map['note']),
        createdAt: asDateTime(map['createdAt']),
      );

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'type': type,
        'kind': kind,
        'amountPaise': amountPaise,
        'balanceAfter': balanceAfter,
        'ref': ref,
        'note': note,
        'createdAt': toIso(createdAt),
      };
}

/// payment_orders/{rzpOrderId}
class PaymentOrder {
  const PaymentOrder({required this.id, required this.uid, required this.amountPaise, this.offerId, this.bonusPaise = 0, this.status = 'created'});

  final String id;
  final String uid;
  final int amountPaise;
  final String? offerId;
  final int bonusPaise;
  final String status; // 'created' | 'paid'

  factory PaymentOrder.fromMap(String id, Map<String, dynamic> map) => PaymentOrder(
        id: id,
        uid: asString(map['uid']),
        amountPaise: asInt(map['amountPaise']),
        offerId: asStringOrNull(map['offerId']),
        bonusPaise: asInt(map['bonusPaise']),
        status: asString(map['status'], 'created'),
      );

  Map<String, dynamic> toMap() => {'uid': uid, 'amountPaise': amountPaise, 'offerId': offerId, 'bonusPaise': bonusPaise, 'status': status};
}
