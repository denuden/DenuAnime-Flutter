import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

// The pages are in hosting/. Google sign-in links to the same addresses.
const privacyPolicyUrl = 'https://denu-anime.web.app/privacy';
const termsUrl = 'https://denu-anime.web.app/terms';

Future<void> openLegalPage(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.of(context);
  var isOpen = false;
  try {
    isOpen = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    isOpen = false;
  }
  if (isOpen) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text("Couldn't open the page. Try again.")),
    );
}

/// Privacy Policy and Terms, side by side or stacked when there is no room.
class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
      decoration: TextDecoration.underline,
      decorationColor: textSecondary,
    );
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        TextButton(
          onPressed: () => openLegalPage(context, privacyPolicyUrl),
          child: Text('Privacy Policy', style: style),
        ),
        TextButton(
          onPressed: () => openLegalPage(context, termsUrl),
          child: Text('Terms', style: style),
        ),
      ],
    );
  }
}

/// Recommends an age, since the ratings come from the API and can be wrong.
class AgeNotice extends StatelessWidget {
  const AgeNotice({super.key});

  @override
  Widget build(BuildContext context) => Text(
    'Some titles have mature themes. Recommended for ages 18 and over.',
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.bodySmall,
  );
}

/// Says the app isn't an official one, and recommends an age.
class FanAppNotice extends StatelessWidget {
  const FanAppNotice({super.key});

  @override
  Widget build(BuildContext context) => Column(
    spacing: 8,
    children: [
      Text(
        'Unofficial fan app. Not affiliated with MyAnimeList, Tenrai or any anime studio.',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const AgeNotice(),
    ],
  );
}
