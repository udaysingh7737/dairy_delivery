import 'package:shared/shared.dart';

/// Email + password sign-in for the admin (Supabase Auth). The admin account is
/// created by the seed script; there is no sign-up.
class AuthRepository {
  Stream<SessionUser?> userChanges() => sessionChanges();

  Future<void> signIn(String email, String password) => supa.auth.signInWithPassword(email: email.trim(), password: password);

  Future<void> signOut() => signOutUser();
}
