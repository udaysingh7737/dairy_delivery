import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart' show SessionUser;

import '../data/auth_repository.dart';

enum AuthStatus { unknown, signedOut, admin, notAdmin }

class AuthState {
  const AuthState(this.status, {this.email});

  final AuthStatus status;
  final String? email;
}

/// App-wide session; the router guard reads it. Only an `admin` role
/// gets in: a customer or rider account that signs in here sees "admins only".
/// (The role is only a convenience for the UI: the API handlers and the
/// row-level-security policies check it again on the server.)
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repo) : super(const AuthState(AuthStatus.unknown)) {
    _sub = _repo.userChanges().listen(_onUser);
  }

  final AuthRepository _repo;
  late final StreamSubscription<SessionUser?> _sub;

  void _onUser(SessionUser? user) {
    if (user == null) return emit(const AuthState(AuthStatus.signedOut));
    emit(AuthState(user.role == 'admin' ? AuthStatus.admin : AuthStatus.notAdmin, email: user.email));
  }

  Future<void> signIn(String email, String password) => _repo.signIn(email, password);

  Future<void> signOut() => _repo.signOut();

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
