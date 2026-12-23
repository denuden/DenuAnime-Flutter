import 'package:denuanime/utils/visited_label.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 22, 14, 30);
  String label(DateTime visited) => visitedLabel(visited, now: now);

  group('REC-8 visited label', () {
    test('REC-8 under a minute, or slightly in the future, is Just now', () {
      expect(label(DateTime(2026, 12, 22, 14, 29, 30)), 'Just now');
      expect(label(DateTime(2026, 12, 22, 14, 31)), 'Just now');
    });

    test('REC-8 minutes and hours of the same day', () {
      expect(label(DateTime(2026, 12, 22, 14, 5)), '25 min ago');
      expect(label(DateTime(2026, 12, 22, 13, 20)), '1 hour ago');
      expect(label(DateTime(2026, 12, 22, 12, 30)), '2 hours ago');
    });

    test('REC-8 the previous day is Yesterday, older shows the date', () {
      expect(label(DateTime(2026, 12, 21, 0, 1)), 'Yesterday');
      expect(label(DateTime(2026, 12, 19, 23)), 'Dec 19, 2026');
    });

    test('REC-8 Yesterday works across a new year', () {
      expect(
        visitedLabel(
          DateTime(2026, 12, 31, 12),
          now: DateTime(2027, 1, 1, 12, 30),
        ),
        'Yesterday',
      );
    });

    test('REC-8 the list sentence keeps the month capital', () {
      String sentence(DateTime visited) => visitedSentence(visited, now: now);
      expect(sentence(now), 'Visited just now');
      expect(sentence(DateTime(2026, 12, 21, 9)), 'Visited yesterday');
      expect(sentence(DateTime(2026, 12, 19)), 'Visited Dec 19, 2026');
    });
  });
}
