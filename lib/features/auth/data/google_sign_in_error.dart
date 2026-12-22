import 'package:denuanime/utils/core/error_message.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// User-facing lines for a failed Google sign-in.
abstract final class GoogleSignInErrorText {
  static const usePassword =
      "This email already has an account. Sign in with your password instead.";
  static const disabled = "This account has been disabled.";
  static const generic =
      "Couldn't sign in with Google. Check your connection and try again.";
}

/// Turns a failed Google sign-in into text that is safe to show on screen.
/// Debug shows the raw error, except for the one case the user can act on.
String googleSignInErrorMessage(Object error, {bool showDetails = kDebugMode}) {
  final code = error is FirebaseAuthException ? error.code : null;
  if (code == 'account-exists-with-different-credential') {
    return GoogleSignInErrorText.usePassword;
  }
  if (showDetails) return error.toString();

  return switch (code) {
    'network-request-failed' => ErrorText.offline,
    'too-many-requests' => ErrorText.busy,
    'user-disabled' => GoogleSignInErrorText.disabled,
    _ => GoogleSignInErrorText.generic,
  };
}
