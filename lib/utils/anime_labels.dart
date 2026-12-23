/// "FALL 2023", or null when nothing is known. Favorites save a missing season
/// as "---" and a missing year as 0.
String? seasonLabel(String? season, int? year) {
  final parts = [
    if (season != null && season.isNotEmpty && season != '---')
      season.toUpperCase(),
    if (year != null && year > 0) '$year',
  ];
  return parts.isEmpty ? null : parts.join(' ');
}

/// "9.2", or "--" when there is no score. Favorites save a missing score as 0.
String scoreLabel(double? score) =>
    score == null || score == 0 ? '--' : '$score';
