import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart' show friendlyError;
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import '../data/auth_repository.dart';

enum LoginStep { enterPhone, sendingCode, enterCode, verifying }

class LoginState {
  const LoginState({this.step = LoginStep.enterPhone, this.phone = '', this.error});

  final LoginStep step;
  final String phone; // E.164, e.g. +919000000001
  final String? error;

  LoginState copyWith({LoginStep? step, String? phone, String? error}) =>
      LoginState(step: step ?? this.step, phone: phone ?? this.phone, error: error);
}

/// Phone → OTP (demo: 123456). On success Supabase signs in and AuthCubit takes over.
class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this._repo) : super(const LoginState());

  final AuthRepository _repo;

  /// [tenDigits] is the number without +91.
  Future<void> sendCode(String tenDigits) async {
    final digits = tenDigits.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 10) return emit(state.copyWith(error: 'Enter your 10-digit mobile number.'));
    final phone = '+91$digits';
    emit(state.copyWith(step: LoginStep.sendingCode, phone: phone));
    try {
      await _repo.sendCode(phone);
      emit(state.copyWith(step: LoginStep.enterCode));
    } on AuthException catch (e) {
      emit(state.copyWith(step: LoginStep.enterPhone, error: _message(e)));
    } catch (_) {
      emit(state.copyWith(step: LoginStep.enterPhone, error: 'No internet connection.'));
    }
  }

  Future<void> verifyCode(String code) async {
    if (code.trim().length != 6) return emit(state.copyWith(error: 'Enter the 6-digit code.'));
    emit(state.copyWith(step: LoginStep.verifying));
    try {
      await _repo.verifyCode(state.phone, code.trim());
    } on AuthException catch (e) {
      emit(state.copyWith(step: LoginStep.enterCode, error: _message(e)));
    } catch (e) {
      // e.g. a wrong OTP or an unknown rider number: the server's own sentence.
      emit(state.copyWith(step: LoginStep.enterCode, error: friendlyError(e)));
    }
  }

  void changeNumber() => emit(const LoginState());

  String _message(AuthException e) => switch (e.code) {
    'otp_expired' || 'invalid_credentials' => 'That code is not right or has expired. Please try again.',
    'validation_failed' || 'phone_provider_disabled' => 'That phone number is not valid.',
    'over_sms_send_rate_limit' || 'over_request_rate_limit' => 'Too many attempts. Please wait a few minutes.',
    _ => e.message,
  };
}
