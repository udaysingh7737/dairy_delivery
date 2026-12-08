import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart' show SessionUser;

import '../data/auth_repository.dart';

/// Where the user is in the sign-in journey. The router's guard reads this.
enum AuthStatus {
  unknown, // app just started, checking the saved session
  signedOut,
  needsProfile, // signed in by phone, no role yet → profile form → registerCustomer
  customer,
  wrongRole, // a rider/admin number opened the customer app
}

class AuthState {
  const AuthState(this.status, {this.uid, this.phone});

  final AuthStatus status;
  final String? uid;
  final String? phone;
}

/// App-wide session. Decides the status from the signed-in user's ROLE (app_metadata),
/// never from anything the client stored itself.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repo) : super(const AuthState(AuthStatus.unknown)) {
    _sub = _repo.userChanges().listen(_onUser);
  }

  final AuthRepository _repo;
  late final StreamSubscription<SessionUser?> _sub;

  void _onUser(SessionUser? user) {
    if (user == null) return emit(const AuthState(AuthStatus.signedOut));
    final status = switch (user.role) {
      'customer' => AuthStatus.customer,
      null => AuthStatus.needsProfile,
      _ => AuthStatus.wrongRole,
    };
    emit(AuthState(status, uid: user.uid, phone: user.phone));
  }

  Future<void> signOut() => _repo.signOut();

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
