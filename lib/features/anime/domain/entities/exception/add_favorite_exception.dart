class FavoriteException implements Exception {
  final String message;

  /// Offline: saved on the phone, and sent once it's online again.
  final bool isQueued;

  FavoriteException([
    this.message = "Failed to add favorite",
    this.isQueued = false,
  ]);

  @override
  String toString() => message;
}
