import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Clears Firestore's offline copy after an account is deleted. That only
/// works before Firestore is first used, so a marker file asks the next app
/// start to do it.
class OfflineData {
  final Future<Directory> Function() folder;

  const OfflineData({this.folder = getApplicationSupportDirectory});

  Future<File> _marker() async =>
      File('${(await folder()).path}/clear_offline_data');

  /// Best effort: the account is already gone when this runs.
  Future<void> clearOnNextStart() async {
    try {
      await (await _marker()).create(recursive: true);
    } catch (e) {
      if (kDebugMode) debugPrint('Offline data marker not saved: $e');
    }
  }

  /// Call before anything uses Firestore. Waits for a signed-out start:
  /// clearing would also drop what a signed-in user saved offline.
  Future<void> clearIfAsked(FirebaseAuth auth, FirebaseFirestore store) async {
    try {
      final marker = await _marker();
      if (!await marker.exists() || auth.currentUser != null) return;
      await store.clearPersistence();
      await marker.delete();
    } catch (e) {
      if (kDebugMode) debugPrint('Offline data not cleared: $e');
    }
  }
}
