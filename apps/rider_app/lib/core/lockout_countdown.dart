import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

/// "2h 08m" until the lockout time ("07:00" IST). Display only: the server decides what is
/// accepted after lockout. Refreshes every 20 s; "Closed" once the time has passed.
class LockoutCountdown extends StatefulWidget {
  const LockoutCountdown({super.key, required this.lockout, this.style});

  final String lockout;
  final TextStyle? style;

  @override
  State<LockoutCountdown> createState() => _LockoutCountdownState();
}

class _LockoutCountdownState extends State<LockoutCountdown> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Minutes left until the lockout; null when it has passed.
  static int? minutesLeft(String lockout, DateTime nowIst) {
    final parts = lockout.split(':');
    final left = int.parse(parts[0]) * 60 + int.parse(parts[1]) - (nowIst.hour * 60 + nowIst.minute);
    return left > 0 ? left : null;
  }

  @override
  Widget build(BuildContext context) {
    final left = minutesLeft(widget.lockout, toIst());
    final text = left == null ? 'Closed' : (left >= 60 ? '${left ~/ 60}h ${(left % 60).toString().padLeft(2, '0')}m' : '${left}m');
    return Text(text, style: widget.style);
  }
}
