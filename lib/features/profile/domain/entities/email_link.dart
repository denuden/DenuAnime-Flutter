/// A verify or change-email link that opened the app:
/// `https://denu-anime.firebaseapp.com/__/auth/links?link=<action link>`.
class EmailLink {
  static const host = 'denu-anime.firebaseapp.com';

  final String code;

  /// True for "change my email", false for "verify my email".
  final bool isEmailChange;

  const EmailLink({required this.code, required this.isEmailChange});

  static bool isEmailLink(Uri uri) =>
      uri.host == host && uri.path.startsWith('/__/auth/links');

  /// Null when it isn't a link the app can finish.
  static EmailLink? parse(Uri uri) {
    if (!isEmailLink(uri)) return null;
    final String code;
    final String? mode;
    try {
      final action = Uri.parse(uri.queryParameters['link'] ?? '');
      code = action.queryParameters['oobCode'] ?? '';
      mode = action.queryParameters['mode'];
    } on FormatException {
      return null; // broken encoding, e.g. "%FF"
    }
    if (code.isEmpty) return null;
    return switch (mode) {
      'verifyEmail' => EmailLink(code: code, isEmailChange: false),
      'verifyAndChangeEmail' => EmailLink(code: code, isEmailChange: true),
      _ => null,
    };
  }
}
