import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Keeps profile photos on this phone. Only a reference to the file is saved
/// with the account, so another phone shows the first letter instead.
class ProfilePhotoStore {
  static const _scheme = 'denuanime-photo:';

  /// Where the photos folder goes. Tests pass a temporary one.
  final Future<Directory> Function() parentFolder;

  /// Where the photo picker leaves its own copies.
  final Future<Directory> Function() temporaryFolder;

  const ProfilePhotoStore({
    this.parentFolder = getApplicationSupportDirectory,
    this.temporaryFolder = getTemporaryDirectory,
  });

  static bool isReference(String? photo) => photo?.startsWith(_scheme) ?? false;

  /// Copies the picked photo and returns its reference. The name is new each
  /// time, or the image cache would keep showing the old photo.
  Future<String> save(String pickedPath, {required String uid}) async {
    final folder = await _folder();
    await folder.create(recursive: true);
    final name = '${uid}_${DateTime.now().microsecondsSinceEpoch}.jpg';
    await File(pickedPath).copy('${folder.path}/$name');
    return '$_scheme$name';
  }

  /// The photo's path, or null when it isn't on this phone. The folder is
  /// looked up every time because iOS moves it on updates.
  Future<String?> pathOf(String reference) async {
    try {
      final file = File(
        '${(await _folder()).path}/${reference.substring(_scheme.length)}',
      );
      return await file.exists() ? file.path : null;
    } catch (e) {
      if (kDebugMode) debugPrint('Profile photo not found: $e');
      return null;
    }
  }

  /// Deletes this user's photos, except [keep], and the picker's temporary
  /// copies. Best effort.
  Future<void> deleteAll({required String uid, String? keep}) async {
    await _deletePickerCopies();
    try {
      final folder = await _folder();
      if (!await folder.exists()) return;
      await for (final entry in folder.list()) {
        final name = entry.uri.pathSegments.last;
        if (name.startsWith('${uid}_') && '$_scheme$name' != keep) {
          await entry.delete();
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Profile photos not deleted: $e');
    }
  }

  Future<void> _deletePickerCopies() async {
    // on a computer this can be the folder every program shares
    const phones = {TargetPlatform.android, TargetPlatform.iOS};
    if (!phones.contains(defaultTargetPlatform)) return;
    final image = RegExp(r'\.(jpe?g|png|webp|heic|gif)$', caseSensitive: false);
    try {
      final folder = await temporaryFolder();
      await for (final entry in folder.list(recursive: true)) {
        // cached_network_image keeps the posters in here
        final isPoster = entry.path.contains('libCachedImageData');
        if (entry is File && !isPoster && image.hasMatch(entry.path)) {
          await entry.delete();
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Picked photos not deleted: $e');
    }
  }

  Future<Directory> _folder() async =>
      Directory('${(await parentFolder()).path}/profile_photos');
}
