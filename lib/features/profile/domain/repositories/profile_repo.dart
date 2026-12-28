import 'package:denuanime/features/profile/domain/entities/email_link.dart';

/// Changes to the signed-in account. Every failure is an `AuthFailure` with
/// text that is safe to show. The new details arrive through the auth stream.
abstract class ProfileRepo {
  /// Asks Firebase for the latest details, e.g. an email verified elsewhere.
  Future<void> refresh();

  /// [pickedPhoto] is the path of a newly chosen photo; null keeps the old one.
  Future<void> updateProfile({required String name, String? pickedPhoto});

  Future<void> sendVerificationEmail();

  /// The email changes only after the link sent to [email] is opened.
  Future<void> updateEmail(String email);
  Future<void> updatePassword(String password);
  Future<void> reauthenticate(String password);

  /// Deletes the user's data, then the account. Without a [password] it asks
  /// for the Google account, and returns false when that picker is closed.
  Future<bool> deleteAccount({String? password});

  Future<void> openEmailLink(EmailLink link);
}
