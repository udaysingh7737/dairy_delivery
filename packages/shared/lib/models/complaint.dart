import 'map_utils.dart';

/// complaints/{orderId} — one complaint per order (addition to CLAUDE.md,
/// a "good to have"). photoUrl's public id on Cloudinary is the order id too,
/// so re-raising before it's resolved overwrites the same photo.
class Complaint {
  const Complaint({
    required this.id,
    required this.uid,
    required this.description,
    this.photoUrl,
    this.status = 'open',
    this.refundPaise = 0,
    this.resolutionNote = '',
    this.resolvedBy,
    this.createdAt,
    this.resolvedAt,
  });

  final String id; // == orderId
  final String uid;
  final String description;
  final String? photoUrl;
  final String status; // 'open' | 'resolved'
  final int refundPaise;
  final String resolutionNote;
  final String? resolvedBy;
  final DateTime? createdAt;
  final DateTime? resolvedAt;

  bool get isOpen => status == 'open';

  factory Complaint.fromMap(String id, Map<String, dynamic> map) => Complaint(
        id: id,
        uid: asString(map['uid']),
        description: asString(map['description']),
        photoUrl: asStringOrNull(map['photoUrl']),
        status: asString(map['status'], 'open'),
        refundPaise: asInt(map['refundPaise']),
        resolutionNote: asString(map['resolutionNote']),
        resolvedBy: asStringOrNull(map['resolvedBy']),
        createdAt: asDateTime(map['createdAt']),
        resolvedAt: asDateTime(map['resolvedAt']),
      );
}
