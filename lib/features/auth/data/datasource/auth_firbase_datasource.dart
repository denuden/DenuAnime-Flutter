import 'package:denuanime/features/auth/data/request/register_request.dart';
import 'package:denuanime/features/auth/data/request/sign_in_request.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthFirebaseDatasource {
  final FirebaseAuth auth;
  final GoogleSignIn google;
  Future<void>? _googleReady;

  AuthFirebaseDatasource(this.auth, this.google);

  Stream<User?> authStateChanges() {
    return auth.userChanges();
  }

  Future<UserCredential?> signInWithEmail(SignInRequest request) {
    return auth.signInWithEmailAndPassword(
      email: request.email,
      password: request.password,
    );
  }

  Future<UserCredential?> registerWithEmail(RegisterRequest request) {
    return auth.createUserWithEmailAndPassword(
      email: request.email,
      password: request.password,
    );
  }

  Future<void> sendPasswordReset(String email) {
    return auth.sendPasswordResetEmail(email: email);
  }

  /// Opens the Google account picker, then signs in to Firebase with the
  /// chosen account. Throws [GoogleSignInException] when the picker is closed.
  Future<UserCredential> signInWithGoogle() async {
    final credential = await pickGoogleAccount();
    try {
      return await auth.signInWithCredential(credential);
    } catch (_) {
      // Forget the picked account, so the next try starts from the picker.
      await _signOutGoogle();
      rethrow;
    }
  }

  /// Opens the Google account picker. Throws [GoogleSignInException] when it
  /// is closed.
  Future<AuthCredential> pickGoogleAccount() async {
    await _initGoogle();
    final account = await google.authenticate();
    return GoogleAuthProvider.credential(
      idToken: account.authentication.idToken,
    );
  }

  /// Takes back the access this app got from Google. Best effort: the account
  /// is already deleted when this runs.
  Future<void> disconnectGoogle() async {
    try {
      await _initGoogle();
      await google.disconnect();
    } catch (e) {
      if (kDebugMode) debugPrint('Google disconnect failed: $e');
    }
  }

  Future<void> signOut() async {
    await _signOutGoogle();
    await auth.signOut();
  }

  // The plugin must be initialized exactly once, before any other call.
  // The client IDs come from google-services.json (Android) and Info.plist
  // (iOS). A failed init is forgotten so the next tap can try again.
  Future<void> _initGoogle() async {
    try {
      await (_googleReady ??= google.initialize());
    } catch (_) {
      _googleReady = null;
      rethrow;
    }
  }

  // Best effort: a Google error must not keep the user signed in to the app.
  Future<void> _signOutGoogle() async {
    try {
      await _initGoogle();
      await google.signOut();
    } catch (e) {
      if (kDebugMode) debugPrint('Google sign-out failed: $e');
    }
  }
}
