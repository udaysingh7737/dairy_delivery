import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';

/// Who is signed in, as far as the apps care. The [role] comes ONLY from the
/// token's app_metadata, which only the server can write (registerCustomer,
/// adminCreateRider, the seed): a client can't give itself a role.
class SessionUser {
  const SessionUser({required this.uid, this.phone, this.email, this.role});

  final String uid;
  final String? phone; // E.164 with a leading +
  final String? email;
  final String? role; // 'customer' | 'rider' | 'admin' | null (signed in, not registered yet)

  factory SessionUser.fromUser(User user) {
    final phone = user.phone;
    return SessionUser(
      uid: user.id,
      phone: (phone == null || phone.isEmpty) ? null : (phone.startsWith('+') ? phone : '+$phone'),
      email: user.email,
      role: user.appMetadata['role'] as String?,
    );
  }
}

/// Emits the current user now, then again on sign-in, sign-out and token refresh
/// (so a freshly granted role shows up without restarting the app).
Stream<SessionUser?> sessionChanges() async* {
  final current = supa.auth.currentUser;
  yield current == null ? null : SessionUser.fromUser(current);
  await for (final state in supa.auth.onAuthStateChange) {
    final user = state.session?.user;
    yield user == null ? null : SessionUser.fromUser(user);
  }
}

/// Demo phone login (no SMS provider): the `phone-login` function checks the OTP (123456 for
/// everybody) and returns a one-time token, which we trade for a normal session. [app] says
/// which app is asking: only the customer app may create a new account.
Future<void> signInWithPhone(String phoneE164, String otp, {required String app}) async {
  final res = await supa.functions.invoke('phone-login', body: {'phone': phoneE164, 'otp': otp, 'app': app});
  final tokenHash = (res.data as Map)['tokenHash'] as String;
  await supa.auth.verifyOTP(tokenHash: tokenHash, type: OtpType.magiclink);
}

/// Gets a new token (used after registerCustomer grants the `customer` role).
Future<void> refreshSession() => supa.auth.refreshSession();

Future<void> signOutUser() => supa.auth.signOut();
