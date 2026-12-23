import 'package:denuanime/utils/datetime_formatter.dart';

/// "Just now", "25 min ago", "2 hours ago", "Yesterday", then "Dec 19, 2026".
String visitedLabel(DateTime visited, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final elapsed = today.difference(visited);

  // also covers a server date slightly ahead of the phone's clock
  if (elapsed.inMinutes < 1) return 'Just now';
  if (elapsed.inHours < 1) return '${elapsed.inMinutes} min ago';

  final day = DateTime(visited.year, visited.month, visited.day);
  if (day == DateTime(today.year, today.month, today.day)) {
    return elapsed.inHours == 1 ? '1 hour ago' : '${elapsed.inHours} hours ago';
  }
  if (day == DateTime(today.year, today.month, today.day - 1)) {
    return 'Yesterday';
  }
  return DateTimeFormatter.format(visited, 'MMM d, yyyy');
}

/// The same label inside a sentence: "Visited yesterday".
String visitedSentence(DateTime visited, {DateTime? now}) {
  final label = visitedLabel(visited, now: now);
  return switch (label) {
    'Just now' || 'Yesterday' => 'Visited ${label.toLowerCase()}',
    _ => 'Visited $label',
  };
}
