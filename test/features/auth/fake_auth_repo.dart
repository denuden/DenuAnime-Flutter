import 'dart:async';

import 'package:denuanime/features/auth/domain/entities/app_user_model.dart';
import 'package:denuanime/features/auth/domain/repositories/auth_repo.dart';
import 'package:flutter_test/flutter_test.dart';

const testUser = AppUserModel(uid: 'uid-1', name: 'Ken', email: 'ken@test.com');

/// Starts with [user] signed in, or as a guest when null. Sign-in and sign-out
/// stay pending until the test completes them.
class FakeAuthRepo extends Fake implements AuthRepo {
  final AppUserModel? user;
  final users = StreamController<AppUserModel?>();
  final signOutResult = Completer<void>();
  final signInResult = Completer<AppUserModel?>();

  FakeAuthRepo(this.user) {
    users.add(user);
  }

  @override
  Stream<AppUserModel?> authStateChanges() => users.stream;
  @override
  Future<void> signOut() => signOutResult.future;
  @override
  Future<AppUserModel?> signInWithGoogle() => signInResult.future;
}
