import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../data/auth_repository.dart';

class ProfileState {
  const ProfileState({this.saving = false, this.saved = false, this.error});

  final bool saving;

  /// True once an EDIT (not the first-time setup) has been saved: the page
  /// pops itself, since there is no role change here to wait for.
  final bool saved;
  final String? error;
}

/// First-time setup (→ registerCustomer) and later edits (→ a direct update,
/// CLAUDE.md's one client write) share this cubit: same fields, same checks.
class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(this._repo, {this.isEdit = false}) : super(const ProfileState());

  final AuthRepository _repo;

  /// False (default) = new customer's first profile. True = an existing
  /// customer editing their own details from Home.
  final bool isEdit;

  /// Quick picks shown as chips; the customer can also type their own.
  static const instructionPresets = ['Ring bell', 'Leave at door', 'Hang bag on gate'];

  Future<void> submit({
    required String name,
    required String address,
    required double? lat,
    required double? lng,
    required String instructions,
  }) async {
    if (name.trim().isEmpty || address.trim().isEmpty) {
      return emit(const ProfileState(error: 'Please enter your name and delivery address.'));
    }
    // The rider navigates to these coordinates, so a typed address alone is not enough.
    if (lat == null || lng == null) {
      return emit(const ProfileState(error: 'Please choose your delivery location: use current location or pick it on the map.'));
    }
    emit(const ProfileState(saving: true));
    try {
      if (isEdit) {
        await _repo.updateProfile(name: name.trim(), addressText: address.trim(), lat: lat, lng: lng, instructions: instructions.trim());
        emit(const ProfileState(saved: true));
      } else {
        await _repo.register(name: name.trim(), addressText: address.trim(), lat: lat, lng: lng, instructions: instructions.trim());
        // AuthCubit sees the new role claim and the router moves to Home.
      }
    } catch (e) {
      emit(ProfileState(error: friendlyError(e)));
    }
  }
}
