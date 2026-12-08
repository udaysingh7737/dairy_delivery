import 'package:shared/shared.dart';

/// Phone + OTP sign-in (demo OTP 123456, no SMS) and the role. Riders are created by the admin
/// (adminCreateRider), so there is no registration here.
class AuthRepository {
  Stream<SessionUser?> userChanges() => sessionChanges();

  /// No SMS is sent (no SMS provider): the code is always the demo OTP.
  Future<void> sendCode(String phoneE164) async {}

  /// Only numbers the admin added as riders can sign in here.
  Future<void> verifyCode(String phoneE164, String code) => signInWithPhone(phoneE164, code, app: 'rider');

  Future<void> signOut() => signOutUser();
}
