import 'package:denuanime/features/anime/domain/entities/external_model.dart';
import 'package:denuanime/features/anime/presentation/common/external_link_labels.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('APP-10 external link labels', () {
    test('APP-10 unique names stay as they are', () {
      final labels = externalLinkLabels(const [
        ExternalModel(name: 'Official Site', url: 'https://example.jp'),
        ExternalModel(name: 'AniDB', url: 'https://anidb.net/a1'),
      ]);
      expect(labels, ['Official Site', 'AniDB']);
    });

    test('APP-10 same-name Wikipedia links show their language', () {
      final labels = externalLinkLabels(const [
        ExternalModel(
          name: 'Wikipedia',
          url: 'https://en.wikipedia.org/wiki/X',
        ),
        ExternalModel(
          name: 'Wikipedia',
          url: 'https://ja.wikipedia.org/wiki/X',
        ),
      ]);
      expect(labels, ['Wikipedia (EN)', 'Wikipedia (JA)']);
    });

    test('APP-10 same name on other sites shows the host', () {
      final labels = externalLinkLabels(const [
        ExternalModel(name: 'Official', url: 'https://www.foo.com'),
        ExternalModel(name: 'Official', url: 'https://bar.co.jp/'),
      ]);
      expect(labels, ['Official (foo.com)', 'Official (bar.co.jp)']);
    });

    test('APP-10 still-equal labels get a number', () {
      final labels = externalLinkLabels(const [
        ExternalModel(name: 'Twitter', url: 'https://twitter.com/a'),
        ExternalModel(name: 'Twitter', url: 'https://twitter.com/b'),
      ]);
      expect(labels, ['Twitter (twitter.com)', 'Twitter (twitter.com) 2']);
    });

    test('APP-10 missing name shows ---', () {
      expect(externalLinkLabels(const [ExternalModel(url: 'x')]), ['---']);
    });
  });
}
