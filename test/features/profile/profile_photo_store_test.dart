import 'dart:io';

import 'package:denuanime/features/profile/data/profile_photo_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'PROF-2 PROF-9 keeps only the newest photo, and only its owner loses it',
    () async {
      final parent = await Directory.systemTemp.createTemp('denuanime_photos');
      addTearDown(() => parent.delete(recursive: true));
      final cache = await Directory(
        '${parent.path}/cache/id',
      ).create(recursive: true);
      final store = ProfilePhotoStore(
        parentFolder: () async => parent,
        temporaryFolder: () async => Directory('${parent.path}/cache'),
      );
      final poster = File('${parent.path}/cache/libCachedImageData/a.jpg');
      await poster.create(recursive: true);
      final picked = File('${cache.path}/picked.jpg')..writeAsStringSync('x');

      final other = await store.save(picked.path, uid: 'other');
      final old = await store.save(picked.path, uid: 'me');
      await Future<void>.delayed(const Duration(milliseconds: 2));
      final latest = await store.save(picked.path, uid: 'me');
      expect(ProfilePhotoStore.isReference(latest), isTrue);
      expect(ProfilePhotoStore.isReference('https://a.b/c.jpg'), isFalse);

      await store.deleteAll(uid: 'me', keep: latest);
      expect(await store.pathOf(old), isNull);
      expect(File((await store.pathOf(latest))!).existsSync(), isTrue);

      await store.deleteAll(uid: 'me');
      expect(await store.pathOf(latest), isNull);
      expect(await store.pathOf(other), isNotNull);
      expect(picked.existsSync(), isFalse);
      expect(poster.existsSync(), isTrue);
    },
  );
}
