import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/model/_model.dart';

class UserCredentialCubit extends Cubit<UserCredential?> {
  UserCredentialCubit() : super(null);

  /// Set user (after login)
  void emitSetValue(UserCredential user) {
    emit(user);
  }

  /// Update specific fields using copyWith
  void updateModel({
    int? id,
    String? username,
    String? pinCode,
    String? name,
    String? referenceNumber,
    String? email,
    String? tabletAssigned,
  }) {
    if (state == null) return;

    emit(state!.copyWith(
      id: id,
      username: username,
      pinCode: pinCode,
      name: name,
      referenceNumber: referenceNumber,
      email: email,
      tabletAssigned: tabletAssigned,
    ));
  }

  /// Clear user (logout)
  void clearUser() {
    emit(null);
  }
}