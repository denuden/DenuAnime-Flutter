final _spoiler = RegExp(r'\[Spoiler\](.*?)\[/Spoiler\]', dotAll: true);

/// Cuts [text] at about [maxChars], but never inside a spoiler: a half tag is
/// not hidden, so its text would show.
String truncateAbout(String text, int maxChars) {
  if (text.length <= maxChars) return text;

  var cut = maxChars;
  for (final spoiler in _spoiler.allMatches(text)) {
    if (spoiler.start < cut && spoiler.end > cut) {
      // before the spoiler, or after it when the text starts with one
      cut = spoiler.start > 0 ? spoiler.start : spoiler.end;
      break;
    }
  }
  if (cut >= text.length) return text;
  return "${text.substring(0, cut).trimRight()}...";
}
