import 'dart:async';

import 'package:denuanime/features/auth/domain/entities/auth_failure.dart';
import 'package:denuanime/features/profile/domain/entities/email_link.dart';
import 'package:denuanime/features/profile/domain/repositories/profile_repo.dart';

/// Records every call. [failures] are thrown one by one, first call first.
class FakeProfileRepo implements ProfileRepo {
  final calls = <String>[];
  final failures = <AuthFailure>[];

  /// When set, every action waits for it.
  Completer<void>? gate;
  bool isPickerClosed = false;

  Future<void> _record(String call) async {
    calls.add(call);
    await gate?.future;
    if (failures.isNotEmpty) throw failures.removeAt(0);
  }

  @override
  Future<void> refresh() async => calls.add('refresh');
  @override
  Future<void> updateProfile({required String name, String? pickedPhoto}) =>
      _record('updateProfile $name $pickedPhoto');
  @override
  Future<void> sendVerificationEmail() => _record('sendVerificationEmail');
  @override
  Future<void> updateEmail(String email) => _record('updateEmail $email');
  @override
  Future<void> updatePassword(String password) =>
      _record('updatePassword $password');
  @override
  Future<void> reauthenticate(String password) =>
      _record('reauthenticate $password');
  @override
  Future<bool> deleteAccount({String? password}) async {
    await _record('deleteAccount $password');
    return !isPickerClosed;
  }

  @override
  Future<void> openEmailLink(EmailLink link) =>
      _record('openEmailLink ${link.code} ${link.isEmailChange}');
}
