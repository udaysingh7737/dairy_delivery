import 'map_utils.dart';

/// streaks/{uid}
class Streak {
  const Streak({this.current = 0, this.best = 0, this.lastDate, this.badges = const []});

  final int current;
  final int best;
  final String? lastDate;
  final List<String> badges; // e.g. 'streak_7'

  static const milestones = [7, 30, 90];

  /// Next milestone still ahead of [current], or null once all are reached.
  int? get nextMilestone {
    for (final m in milestones) {
      if (current < m) return m;
    }
    return null;
  }

  factory Streak.fromMap(Map<String, dynamic> map) => Streak(
        current: asInt(map['current']),
        best: asInt(map['best']),
        lastDate: asStringOrNull(map['lastDate']),
        badges: asStringList(map['badges']),
      );

  Map<String, dynamic> toMap() => {'current': current, 'best': best, 'lastDate': lastDate, 'badges': badges};
}

/// rewards/{uid}_{milestone}. kind: 'badge' (7) | 'free_curd' (30) | 'wallet_credit' (90).
class Reward {
  const Reward({required this.id, required this.uid, required this.milestone, required this.kind, this.orderId, this.createdAt});

  final String id;
  final String uid; // addition to CLAUDE.md, for rules/queries
  final int milestone;
  final String kind;
  final String? orderId; // addition: which order carries the free curd
  final DateTime? createdAt;

  factory Reward.fromMap(String id, Map<String, dynamic> map) => Reward(
        id: id,
        uid: asString(map['uid']),
        milestone: asInt(map['milestone']),
        kind: asString(map['kind']),
        orderId: asStringOrNull(map['orderId']),
        createdAt: asDateTime(map['createdAt']),
      );

  Map<String, dynamic> toMap() => {'uid': uid, 'milestone': milestone, 'kind': kind, 'orderId': orderId, 'createdAt': toIso(createdAt)};
}
