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
  static const generic = "Something went wrong. Please try again.";
}

/// Known codes get the same friendly line everywhere. Anything else is raw in
/// debug only.
String emailAuthErrorMessage(Object error, {bool showDetails = kDebugMode}) {
  final code = error is FirebaseAuthException ? error.code : null;

  return switch (code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => EmailAuthErrorText.wrongCredentials,
    'email-already-in-use' => EmailAuthErrorText.emailInUse,
    'weak-password' => EmailAuthErrorText.weakPassword,
    'invalid-email' => EmailAuthErrorText.invalidEmail,
    'user-disabled' => EmailAuthErrorText.disabled,
    'network-request-failed' => ErrorText.offline,
    'too-many-requests' => ErrorText.busy,
    _ => showDetails ? error.toString() : EmailAuthErrorText.generic,
  };
}
