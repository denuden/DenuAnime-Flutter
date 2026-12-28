import 'package:denuanime/features/auth/domain/entities/auth_failure.dart';
import 'package:denuanime/features/profile/domain/entities/email_link.dart';
import 'package:denuanime/features/profile/presentation/email_link_handler.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_profile_repo.dart';

Uri _link(String mode) => Uri.https(EmailLink.host, '/__/auth/links', {
  'link': Uri.https(EmailLink.host, '/__/auth/action', {
    'mode': mode,
    'oobCode': 'abc',
  }).toString(),
});

void main() {
  test('PROF-12 reads verify and change-email links only', () {
    expect(EmailLink.parse(_link('verifyEmail'))?.code, 'abc');
    expect(EmailLink.parse(_link('verifyEmail'))?.isEmailChange, isFalse);
    expect(
      EmailLink.parse(_link('verifyAndChangeEmail'))?.isEmailChange,
      isTrue,
    );
    expect(EmailLink.parse(_link('resetPassword')), isNull);
    expect(
      EmailLink.parse(Uri.https(EmailLink.host, '/__/auth/links')),
      isNull,
    );
    expect(
      EmailLink.parse(
        Uri.parse('https://${EmailLink.host}/__/auth/links?link=%FF'),
      ),
      isNull,
    );
    expect(
      EmailLink.parse(_link('verifyEmail').replace(host: 'evil.example')),
      isNull,
    );
  });

  Future<FakeProfileRepo> pumpApp(WidgetTester tester) async {
    final repo = FakeProfileRepo();
    final navigatorKey = GlobalKey<NavigatorState>();
    final messengerKey = GlobalKey<ScaffoldMessengerState>();
    await tester.pumpWidget(
      EmailLinkHandler(
        profileRepo: repo,
        navigatorKey: navigatorKey,
        messengerKey: messengerKey,
        child: MaterialApp(
          navigatorKey: navigatorKey,
          scaffoldMessengerKey: messengerKey,
          home: const Scaffold(body: Text('home')),
        ),
      ),
    );
    return repo;
  }

  Future<void> tapLink(WidgetTester tester, Uri uri) async {
    await tester.binding.handlePushRoute(uri.toString());
    await tester.pumpAndSettle();
  }

  testWidgets('PROF-12 a link finishes in the open app', (tester) async {
    final repo = await pumpApp(tester);
    await tapLink(tester, _link('verifyEmail'));
    expect(repo.calls, ['openEmailLink abc false']);
    expect(find.text('Email verified'), findsOneWidget);
    expect(find.text('Checking your link...'), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('PROF-12 an old or broken link says so', (tester) async {
    final repo = await pumpApp(tester);
    repo.failures.add(const AuthFailure('This link is old'));
    await tapLink(tester, _link('verifyAndChangeEmail'));
    expect(find.text('This link is old'), findsOneWidget);
    expect(find.text('Checking your link...'), findsNothing);

    await tapLink(tester, _link('resetPassword'));
    expect(find.textContaining("Couldn't open this link"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PROF-12 a changed email says to sign in again', (tester) async {
    await pumpApp(tester);
    await tapLink(tester, _link('verifyAndChangeEmail'));
    expect(find.textContaining('Sign in with your new email'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('PROF-12 a link also works when it starts the app', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = _link(
      'verifyEmail',
    ).toString();
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final repo = await pumpApp(tester);
    await tester.pumpAndSettle();
    expect(repo.calls, ['openEmailLink abc false']);
    expect(find.text('home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
