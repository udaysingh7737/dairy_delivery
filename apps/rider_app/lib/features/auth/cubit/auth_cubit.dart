import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart' show SessionUser;

import '../data/auth_repository.dart';

enum AuthStatus { unknown, signedOut, rider, notRider }

class AuthState {
  const AuthState(this.status, {this.uid});

  final AuthStatus status;
  final String? uid;
}

/// App-wide session; the router guard reads it. Only a `rider` role
/// gets in — a customer or admin number sees "riders only".
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repo) : super(const AuthState(AuthStatus.unknown)) {
    _sub = _repo.userChanges().listen(_onUser);
  }

  final AuthRepository _repo;
  late final StreamSubscription<SessionUser?> _sub;

  void _onUser(SessionUser? user) {
    if (user == null) return emit(const AuthState(AuthStatus.signedOut));
    emit(AuthState(user.role == 'rider' ? AuthStatus.rider : AuthStatus.notRider, uid: user.uid));
  }

  Future<void> signOut() => _repo.signOut();

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
