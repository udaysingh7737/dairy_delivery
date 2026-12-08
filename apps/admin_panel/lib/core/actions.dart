import 'package:shared/shared.dart';

import 'widgets.dart';

/// Runs an admin action (a callable) and tells the admin how it went.
/// Returns true on success. Errors are shown in plain words, never swallowed.
Future<bool> runAction(Future<void> Function() action, {String? success}) async {
  try {
    await action();
    if (success != null) showSnack(success);
    return true;
  } catch (e) {
    showSnack(friendlyError(e));
    return false;
  }
}
