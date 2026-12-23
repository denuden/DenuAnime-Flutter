import 'package:denuanime/utils/anime_labels.dart';
import 'package:denuanime/utils/truncate_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('APP-24 a shortened bio never shows spoiler text', () {
    test('cut inside a spoiler moves to before it', () {
      expect(
        truncateAbout('Hero. [Spoiler]He dies.[/Spoiler] End.', 18),
        'Hero....',
      );
    });
    test('a bio that starts with a spoiler keeps the whole spoiler', () {
      expect(
        truncateAbout('[Spoiler]He dies.[/Spoiler] The end.', 12),
        '[Spoiler]He dies.[/Spoiler]...',
      );
    });
    test('a cut outside spoilers stays', () {
      expect(truncateAbout('abcdefgh', 3), 'abc...');
      expect(truncateAbout('abc', 3), 'abc');
    });
  });

  test('APP-25 season and score read the same everywhere', () {
    expect(seasonLabel('fall', 2023), 'FALL 2023');
    expect(seasonLabel(null, 2023), '2023');
    expect(seasonLabel('---', 0), isNull);
    expect(scoreLabel(9.2), '9.2');
    expect(scoreLabel(0), '--');
    expect(scoreLabel(null), '--');
  });
}
