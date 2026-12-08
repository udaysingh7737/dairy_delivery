import 'package:shared/shared.dart';

import '../../../core/device_id.dart';

/// Phone + OTP sign-in (demo OTP 123456, no SMS), the role, and customer registration.
class AuthRepository {
  AuthRepository({FunctionsClient? functions, DeviceId? deviceId})
    : _functions = functions ?? FunctionsClient(),
      _deviceId = deviceId ?? DeviceId();

  final FunctionsClient _functions;
  final DeviceId _deviceId;

  /// Fires on sign-in, sign-out AND token refresh, so a freshly granted role
  /// (after registerCustomer) is picked up without restarting.
  Stream<SessionUser?> userChanges() => sessionChanges();

  /// No SMS is sent (no SMS provider): the code is always the demo OTP.
  Future<void> sendCode(String phoneE164) async {}

  /// New and existing customers alike: an unknown number becomes a new account.
  Future<void> verifyCode(String phoneE164, String code) => signInWithPhone(phoneE164, code, app: 'customer');

  /// Creates the customer profile + wallet + streak on the server and gives the
  /// account the `customer` role. The session is then refreshed so the role shows.
  Future<void> register({
    required String name,
    required String addressText,
    required double lat,
    required double lng,
    required String instructions,
  }) async {
    final needsRefresh = await _functions.registerCustomer(
      name: name,
      addressText: addressText,
      lat: lat,
      lng: lng,
      instructions: instructions,
      deviceId: await _deviceId.get(),
    );
    if (needsRefresh) await refreshSession();
  }

  Future<void> signOut() => signOutUser();

  /// The one business write a client makes directly (CLAUDE.md rule 3): the
  /// `users` table only grants UPDATE on these three columns to the owning
  /// row's user, so this can never touch money, orders or anyone else's row.
  Future<void> updateProfile({required String name, required String addressText, required double lat, required double lng, required String instructions}) =>
      supa
          .from('users')
          .update(AppUser.profileUpdate(name: name, address: Address(text: addressText, lat: lat, lng: lng), instructions: instructions))
          .eq('id', supa.auth.currentUser!.id);
}
