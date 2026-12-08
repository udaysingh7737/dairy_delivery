import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Wrap the app's home screen: the first Back press shows "Press back again to exit",
/// a second press within [window] closes the app. Use [onBackFirst] to handle Back
/// differently first (e.g. go to the Home tab) and return true if it handled it.
class DoubleBackToExit extends StatefulWidget {
  const DoubleBackToExit({super.key, required this.child, this.onBackFirst, this.window = const Duration(seconds: 2)});

  final Widget child;
  final bool Function()? onBackFirst;
  final Duration window;

  @override
  State<DoubleBackToExit> createState() => _DoubleBackToExitState();
}

class _DoubleBackToExitState extends State<DoubleBackToExit> {
  Timer? _armed;

  @override
  void dispose() {
    _armed?.cancel();
    super.dispose();
  }

  void _onBack(bool didPop, Object? result) {
    if (didPop) return;
    if (widget.onBackFirst?.call() ?? false) return;
    if (_armed?.isActive ?? false) {
      SystemNavigator.pop();
      return;
    }
    _armed = Timer(widget.window, () {});
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: const Text('Press back again to exit'),
          duration: widget.window,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) => PopScope(canPop: false, onPopInvokedWithResult: _onBack, child: widget.child);
}
