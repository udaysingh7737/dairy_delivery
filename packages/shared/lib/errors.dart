import 'package:supabase_flutter/supabase_flutter.dart';

/// Turns any error from the backend into one sentence a customer or rider can read.
///
/// Our `api` function answers a failed request with `{error: {code, message}}`
/// and an HTTP status. Expected problems (invalid-argument, failed-precondition,
/// not-found, permission-denied) carry a human message: show it as is.
/// Everything else gets a generic line.
String friendlyError(Object error) {
  final code = _codeOf(error);
  if (error is FunctionException) {
    switch (code) {
      case 'invalid-argument':
      case 'failed-precondition':
      case 'not-found':
      case 'permission-denied':
      case 'already-exists':
        return _messageOf(error) ?? 'That request could not be completed.';
      case 'unauthenticated':
        return 'Your session has expired. Please sign in again.';
      case 'unavailable':
        return 'No connection to the server. Please try again.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
  if (error is AuthException) return error.message;
  if (error is PostgrestException) {
    if (error.code == '42501') return 'You do not have access to this.';
  }
  if (isTransientError(error)) return 'You are offline. Please check your connection.';
  return 'Something went wrong. Please try again.';
}

/// True when retrying later may succeed (offline, timeout, server hiccup): used by the rider sync loop.
bool isTransientError(Object error) {
  if (error is FunctionException) {
    // 4xx = the server understood and refused: retrying the same request will not help.
    // 401 is the exception: the session token may just be refreshing, and queued taps must survive that.
    return error.status >= 500 || error.status == 0 || error.status == 401;
  }
  if (error is AuthException || error is PostgrestException) return false;
  return true; // network-level exceptions (SocketException, ClientException, timeouts)
}

String? _codeOf(Object error) {
  if (error is FunctionException) {
    final details = error.details;
    if (details is Map && details['error'] is Map) return (details['error'] as Map)['code'] as String?;
  }
  return null;
}

String? _messageOf(FunctionException error) {
  final details = error.details;
  if (details is Map && details['error'] is Map) return (details['error'] as Map)['message'] as String?;
  return null;
}
