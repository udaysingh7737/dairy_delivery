import 'package:flutter/material.dart';

/// Loading / error / empty states used by every screen.

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator());
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 48, color: Theme.of(context).colorScheme.error),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null) ...[const SizedBox(height: 12), OutlinedButton(onPressed: onRetry, child: const Text('Try again'))],
        ],
      ),
    ),
  );
}

class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.icon, required this.message, this.action});

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    ),
  );
}

/// A FilledButton for admin actions that call a DB function (adjust wallet,
/// resolve a review, save an offer, ...). Edge Function calls can take a
/// few seconds (DB transaction + cold start on the free plan); without this,
/// the button just goes dim and the admin has no sign anything is happening
/// and may click again. [busy] shows a small spinner next to the label and
/// disables the button; pass the same async handler you would to FilledButton.
class BusyButton extends StatelessWidget {
  const BusyButton({super.key, required this.busy, required this.onPressed, required this.child});

  final bool busy;
  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: busy ? null : onPressed,
    child: busy
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: 10),
              child,
            ],
          )
        : child,
  );
}

/// A Switch for an admin toggle backed by a DB function (product/offer
/// "active", ...). [value] always reflects live data from the server, so a
/// plain Switch just sits still — with no visible change at all — for the
/// whole round trip, and the admin can't tell whether the tap registered
/// (and may tap again). This shows a small spinner in its place meanwhile.
class BusySwitch extends StatefulWidget {
  const BusySwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final Future<void> Function(bool) onChanged;

  @override
  State<BusySwitch> createState() => _BusySwitchState();
}

class _BusySwitchState extends State<BusySwitch> {
  bool _pending = false;

  @override
  Widget build(BuildContext context) {
    if (_pending) {
      return const SizedBox(
        width: 40,
        height: 24,
        child: Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))),
      );
    }
    return Switch(
      value: widget.value,
      onChanged: (v) async {
        setState(() => _pending = true);
        await widget.onChanged(v);
        if (mounted) setState(() => _pending = false);
      },
    );
  }
}

/// App-wide messenger so non-widget code (push handler, delivered watcher)
/// can show a SnackBar on whatever screen is open.
final GlobalKey<ScaffoldMessengerState> messengerKey = GlobalKey<ScaffoldMessengerState>();

void showSnack(String message) => messengerKey.currentState?.showSnackBar(SnackBar(content: Text(message)));
