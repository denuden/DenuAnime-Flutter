import 'package:denuanime/features/auth/data/email_auth_error.dart';
import 'package:denuanime/features/auth/data/datasource/auth_firbase_datasource.dart';
import 'package:denuanime/features/auth/data/google_sign_in_error.dart';
import 'package:denuanime/features/auth/data/request/register_request.dart';
import 'package:denuanime/features/auth/data/request/sign_in_request.dart';
import 'package:denuanime/features/auth/domain/entities/app_user_model.dart';
import 'package:denuanime/features/auth/domain/entities/auth_failure.dart';
import 'package:denuanime/features/auth/domain/repositories/auth_repo.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthFirebaseRepoImpl implements AuthRepo {
  final AuthFirebaseDatasource datasource;

  AuthFirebaseRepoImpl(this.datasource);

  @override
  Stream<AppUserModel?> authStateChanges() {
    return datasource.authStateChanges().map((user) {
      return user == null ? null : _toAppUser(user);
    });
  }

  @override
  Future<AppUserModel?> getCurrentUser() async {
    final currentUser = datasource.auth.currentUser;

    if (currentUser == null) {
      return null;
    } else {
      return AppUserModel(
        uid: currentUser.uid,
        name: currentUser.displayName,
        email: currentUser.email,
        photo: _photoOf(currentUser),
        isEmailVerified: currentUser.emailVerified,
      );
    }
  }

  @override
  Future<AppUserModel?> registerWithEmail(RegisterRequest request) async {
    try {
      final credential = await datasource.registerWithEmail(
        request.copyWith(email: request.email.trim()),
      );

      final user = credential?.user;
      if (user == null) {
        throw const AuthFailure(EmailAuthErrorText.generic);
      }

      //update user's display name
      try {
        await user.updateDisplayName(request.name);
      } catch (e) {
        throw AuthFailure(emailAuthErrorMessage(e));
      }

      return _toAppUser(user);
    } on FirebaseAuthException catch (e) {
      _log(e);
      throw AuthFailure(emailAuthErrorMessage(e), code: e.code);
    } on AuthFailure {
      rethrow;
    } catch (e) {
      throw AuthFailure(emailAuthErrorMessage(e));
    }
  }

  @override
  Future<AppUserModel?> signInWithEmail(SignInRequest request) async {
    try {
      final credential = await datasource.signInWithEmail(
        request.copyWith(email: request.email.trim()),
      );

      final user = credential?.user;
      if (user == null) {
        throw const AuthFailure(EmailAuthErrorText.generic);
      }

      return _toAppUser(user);
    } on FirebaseAuthException catch (e) {
      _log(e);
      throw AuthFailure(emailAuthErrorMessage(e), code: e.code);
    } on AuthFailure {
      rethrow;
    } catch (e) {
      throw AuthFailure(emailAuthErrorMessage(e));
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await datasource.sendPasswordReset(email.trim());
    } on FirebaseAuthException catch (e) {
      _log(e);
      // saying so would tell anyone which emails have an account
      if (e.code == 'user-not-found') return;
      throw AuthFailure(emailAuthErrorMessage(e), code: e.code);
    } catch (e) {
      throw AuthFailure(emailAuthErrorMessage(e));
    }
  }

  @override
  Future<AppUserModel?> signInWithGoogle() async {
    try {
      final credential = await datasource.signInWithGoogle();
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure(GoogleSignInErrorText.generic);
      }

      return _toAppUser(user);
    } on AuthFailure {
      rethrow;
    } on GoogleSignInException catch (e) {
      if (kDebugMode) debugPrint('GoogleSignInException: $e');
      // Android also reports some setup mistakes (wrong SHA-1) as canceled.
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw AuthFailure(googleSignInErrorMessage(e), code: e.code.name);
    } on FirebaseAuthException catch (e) {
      _log(e);
      throw AuthFailure(googleSignInErrorMessage(e), code: e.code);
    } catch (e) {
      throw AuthFailure(googleSignInErrorMessage(e));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await datasource.signOut();
    } catch (e) {
      throw const AuthFailure("Couldn't sign out. Please try again.");
    }
  }

  //? ============ helpers
  AppUserModel _toAppUser(User user) {
    return AppUserModel(
      uid: user.uid,
      email: user.email,
      name: user.displayName,
      photo: _photoOf(user),
      isEmailVerified: user.emailVerified,
    );
  }

  // An email account that Google was added to later can have no photo of its
  // own, so use the one on its Google provider entry.
  String? _photoOf(User user) {
    if (user.photoURL != null) return user.photoURL;
    for (final info in user.providerData) {
      if (info.providerId == GoogleAuthProvider.PROVIDER_ID) {
        return info.photoURL;
      }
    }
    return null;
  }

  void _log(FirebaseAuthException e) {
    if (kDebugMode) {
      debugPrint('FirebaseAuthException: ${e.code} — ${e.message}');
    }
  }
}
