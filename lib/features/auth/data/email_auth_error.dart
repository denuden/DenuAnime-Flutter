import 'package:denuanime/utils/core/error_message.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// User-facing lines for a failed email sign-in or registration.
abstract final class EmailAuthErrorText {
  static const wrongCredentials = "Wrong email or password.";
  static const emailInUse =
      "This email already has an account. Sign in instead.";
  static const weakPassword = "Use a stronger password.";
  static const invalidEmail = "That email address doesn't look right.";
  static const disabled = "This account has been disabled.";
  static const wrongPassword = "Wrong password.";
  static const recentSignIn = "Enter your password again to continue.";
  static const oldLink =
      "This link is old or was already used. Ask for a new one in the app.";
  static const signInAgain = "Please sign in again.";
  static const otherGoogleAccount =
      "That's a different Google account. Choose the one you signed in with.";
  static const generic = "Something went wrong. Please try again.";
}

/// Known codes get the same friendly line everywhere. Anything else is raw in
/// debug only.
String emailAuthErrorMessage(Object error, {bool showDetails = kDebugMode}) {
  var code = error is FirebaseAuthException ? error.code : null;
  // a connection that drops halfway arrives without a code of its own
  final lostConnection = RegExp(
    'failed to connect|i/o error|connection abort|unable to resolve host',
    caseSensitive: false,
  );
  if (error is FirebaseAuthException &&
      lostConnection.hasMatch(error.message ?? '')) {
    code = 'network-request-failed';
  }

  return switch (code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => EmailAuthErrorText.wrongCredentials,
    'email-already-in-use' => EmailAuthErrorText.emailInUse,
    'weak-password' ||
    'password-does-not-meet-requirements' => EmailAuthErrorText.weakPassword,
    'requires-recent-login' => EmailAuthErrorText.recentSignIn,
    'expired-action-code' ||
    'invalid-action-code' => EmailAuthErrorText.oldLink,
    'user-token-expired' ||
    'invalid-user-token' => EmailAuthErrorText.signInAgain,
    'user-mismatch' => EmailAuthErrorText.otherGoogleAccount,
    'invalid-email' => EmailAuthErrorText.invalidEmail,
    'user-disabled' => EmailAuthErrorText.disabled,
    'network-request-failed' => ErrorText.offline,
    'too-many-requests' => ErrorText.busy,
    _ => showDetails ? error.toString() : EmailAuthErrorText.generic,
  };
}
