/// An anime rated for adults or for nudity, which the app never shows (PLAY-3).
class UnavailableAnimeException implements Exception {
  static const message = "This title isn't available";

  const UnavailableAnimeException();

  @override
  String toString() => message;
}
