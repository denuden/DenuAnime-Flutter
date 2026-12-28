import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:denuanime/features/auth/data/datasource/auth_firbase_datasource.dart';
import 'package:denuanime/features/auth/data/email_auth_error.dart';
import 'package:denuanime/features/auth/data/google_sign_in_error.dart';
import 'package:denuanime/features/auth/domain/entities/auth_failure.dart';
import 'package:denuanime/features/profile/data/profile_photo_store.dart';
import 'package:denuanime/features/profile/domain/entities/email_link.dart';
import 'package:denuanime/features/profile/domain/repositories/profile_repo.dart';
import 'package:denuanime/utils/core/offline_data.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class ProfileFirebaseRepoImpl implements ProfileRepo {
  final AuthFirebaseDatasource datasource;
  final FirebaseFirestore firestore;
  final ProfilePhotoStore photos;
  final OfflineData offlineData;

  ProfileFirebaseRepoImpl(
    this.datasource,
    this.firestore, {
    this.photos = const ProfilePhotoStore(),
    this.offlineData = const OfflineData(),
  });

  static const _timeout = Duration(seconds: 15);
  static const _maxBatch = 500; // Firestore's own limit
  static const connectionLost =
      "The connection was lost, so your account isn't deleted yet. Some of your list may already be gone. Try again when you're online.";

  User get _user =>
      datasource.auth.currentUser ??
      (throw const AuthFailure(EmailAuthErrorText.signInAgain));

  // Android opens the link in the app. iOS would need a paid Apple developer
  // account for that, so there the link finishes on Firebase's own page.
  ActionCodeSettings? get _linkSettings =>
      defaultTargetPlatform == TargetPlatform.android
      ? ActionCodeSettings(
          url: 'https://${EmailLink.host}',
          handleCodeInApp: true,
          androidPackageName: 'com.gmail.vondenuelle.denuanime',
          androidInstallApp: true,
        )
      : null;

  @override
  Future<void> refresh() => _guard(() async {
    try {
      await datasource.auth.currentUser?.reload();
    } on FirebaseAuthException catch (e) {
      // the email or password was changed, or the account deleted, elsewhere
      const ended = {
        'user-token-expired',
        'invalid-user-token',
        'user-not-found',
        'user-disabled',
      };
      if (ended.contains(e.code)) await datasource.signOut();
      rethrow;
    }
  });

  @override
  Future<void> updateProfile({required String name, String? pickedPhoto}) =>
      _guard(() async {
        final user = _user;
        if (name.trim() != user.displayName) {
          await user.updateDisplayName(name.trim());
        }
        if (pickedPhoto == null) return;
        final photo = await photos.save(pickedPhoto, uid: user.uid);
        try {
          await user.updatePhotoURL(photo);
        } catch (_) {
          await photos.deleteAll(uid: user.uid, keep: user.photoURL);
          rethrow;
        }
        await photos.deleteAll(uid: user.uid, keep: photo);
      });

  @override
  Future<void> sendVerificationEmail() =>
      _guard(() => _user.sendEmailVerification(_linkSettings));

  @override
  Future<void> updateEmail(String email) =>
      _guard(() => _user.verifyBeforeUpdateEmail(email.trim(), _linkSettings));

  @override
  Future<void> updatePassword(String password) =>
      _guard(() => _user.updatePassword(password));

  @override
  Future<void> reauthenticate(String password) => _guard(() async {
    await _user.reauthenticateWithCredential(_passwordCredential(password));
  });

  AuthCredential _passwordCredential(String password) =>
      EmailAuthProvider.credential(
        email: _user.email ?? '',
        password: password,
      );

  @override
  Future<bool> deleteAccount({String? password}) async {
    final AuthCredential credential;
    if (password != null) {
      credential = _passwordCredential(password);
    } else {
      try {
        credential = await datasource.pickGoogleAccount();
      } on GoogleSignInException catch (e) {
        if (e.code == GoogleSignInExceptionCode.canceled) return false;
        throw AuthFailure(googleSignInErrorMessage(e), code: e.code.name);
      }
    }

    await _guard(() async {
      final user = _user;
      // Firebase wants a recent sign-in, so this is also the password or
      // Google account check: nothing is deleted before it passes
      await user.reauthenticateWithCredential(credential).timeout(_timeout);
      await _deleteData(user.uid);
      await user.delete().timeout(_timeout);

      await photos.deleteAll(uid: user.uid);
      await offlineData.clearOnNextStart();
      if (password == null) await datasource.disconnectGoogle();
    });
    return true;
  }

  // Read from the server: offline, the phone's copy could miss some, and
  // those would stay online for good.
  Future<void> _deleteData(String uid) async {
    const fromServer = GetOptions(source: Source.server);
    final favorites = await firestore
        .collection('users')
        .doc(uid)
        .collection('favorites')
        .get(fromServer)
        .timeout(_timeout);
    final recents = await firestore
        .collection('recents')
        .where('userId', isEqualTo: uid)
        .get(fromServer)
        .timeout(_timeout);

    final docs = [
      for (final doc in favorites.docs) doc.reference,
      for (final doc in recents.docs) doc.reference,
    ];
    for (var i = 0; i < docs.length; i += _maxBatch) {
      final batch = firestore.batch();
      docs.skip(i).take(_maxBatch).forEach(batch.delete);
      // offline, a write never finishes; deleting twice is safe
      await batch.commit().timeout(_timeout);
    }
  }

  @override
  Future<void> openEmailLink(EmailLink link) => _guard(() async {
    await datasource.auth.applyActionCode(link.code);
    // The link has worked. Changing the email ends the session, so a failed
    // reload here is normal: refresh signs out and the app asks to sign in.
    try {
      await refresh();
    } on AuthFailure catch (e) {
      if (kDebugMode) debugPrint('Refresh after an email link: $e');
    }
  });

  //? ============ helpers
  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on AuthFailure {
      rethrow;
    } on TimeoutException {
      throw const AuthFailure(connectionLost, code: 'timeout');
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) debugPrint('Profile: ${e.code} — ${e.message}');
      throw AuthFailure(emailAuthErrorMessage(e), code: e.code);
    } on FirebaseException catch (e) {
      if (kDebugMode) debugPrint('Profile: ${e.code} — ${e.message}');
      throw AuthFailure(
        e.code == 'unavailable' ? connectionLost : emailAuthErrorMessage(e),
        code: e.code,
      );
    } catch (e) {
      throw AuthFailure(emailAuthErrorMessage(e));
    }
  }
}
