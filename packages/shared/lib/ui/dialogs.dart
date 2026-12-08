import 'package:flutter/material.dart';

/// One look for every "are you sure?" and "this needs your attention" box in the three apps.

/// Asks a yes/no question. Returns true only when the user taps the confirm button
/// (tapping outside or Back counts as "no"). Use [destructive] for things that are hard to undo.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Yes',
  String cancelLabel = 'Cancel',
  IconData icon = Icons.help_outline,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) {
      final scheme = Theme.of(context).colorScheme;
      final color = destructive ? scheme.error : scheme.primary;
      return AlertDialog(
        icon: Icon(icon, size: 36, color: color),
        title: Text(title, textAlign: TextAlign.center),
        content: Text(message, textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(context, false), child: Text(cancelLabel)),
          FilledButton(
            style: destructive ? FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError) : null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return result ?? false;
}

/// Sign-out confirmation, the same wording in every app. [extra] adds one more sentence (e.g. the rider's unsynced taps).
Future<bool> confirmSignOut(BuildContext context, {String? extra}) => confirmDialog(
  context,
  title: 'Sign out?',
  message: ['You will need to sign in again to use the app.', ?extra].join('\n\n'),
  confirmLabel: 'Sign out',
  icon: Icons.logout,
  destructive: true,
);

/// A message the user must acknowledge, with an optional extra action (e.g. "Open settings").
Future<void> showInfoDialog(
  BuildContext context, {
  required String title,
  required String message,
  IconData icon = Icons.info_outline,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: Icon(icon, size: 36, color: Theme.of(context).colorScheme.primary),
      title: Text(title, textAlign: TextAlign.center),
      content: Text(message, textAlign: TextAlign.center),
      actionsAlignment: MainAxisAlignment.spaceEvenly,
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        if (actionLabel != null)
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              onAction?.call();
            },
            child: Text(actionLabel),
          ),
      ],
    ),
  );
}
