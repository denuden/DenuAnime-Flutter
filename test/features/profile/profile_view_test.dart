import 'dart:async';

import 'package:denuanime/features/auth/domain/cubits/auth_cubit.dart';
import 'package:denuanime/features/auth/domain/entities/app_user_model.dart';
import 'package:denuanime/features/auth/domain/entities/auth_failure.dart';
import 'package:denuanime/features/main/presentation/common/drawer_home.dart';
import 'package:denuanime/features/profile/domain/repositories/profile_repo.dart';
import 'package:denuanime/features/profile/presentation/profile_view.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_auth_repo.dart';
import 'fake_profile_repo.dart';

const _verified = AppUserModel(
  uid: 'uid-1',
  name: 'Ken',
  email: 'ken@test.com',
  isEmailVerified: true,
);
const _googleOnly = AppUserModel(
  uid: 'uid-1',
  name: 'Ken',
  email: 'ken@test.com',
  isEmailVerified: true,
  hasPassword: false,
);

void main() {
  late FakeProfileRepo repo;
  late FakeAuthRepo auth;

  Future<void> pumpProfile(
    WidgetTester tester, {
    AppUserModel user = testUser,
    double scale = 1,
  }) async {
    repo = FakeProfileRepo();
    auth = FakeAuthRepo(user);
    await tester.pumpWidget(
      RepositoryProvider<ProfileRepo>.value(
        value: repo,
        child: BlocProvider(
          create: (_) => AuthCubit(authRepo: auth),
          child: MaterialApp(
            theme: darkMode,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: const ProfileView(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openRow(WidgetTester tester, String label) async {
    await tester.scrollUntilVisible(
      find.text(label),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  Future<void> slide(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Slide to delete'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byIcon(Icons.chevron_right).last,
      const Offset(900, 0),
    );
    await tester.pump();
  }

  testWidgets(
    'PROF-1 PLAY-7 shows the name, email, verified state and age line',
    (tester) async {
      await pumpProfile(tester, user: _verified);
      expect(find.text('Ken'), findsOneWidget);
      expect(find.text('ken@test.com'), findsOneWidget);
      expect(find.text('Email verified'), findsOneWidget);
      expect(find.text('Send link'), findsNothing);
      expect(repo.calls, ['refresh']); // PROF-3
      final notice = find.textContaining('ages 18 and over');
      await tester.scrollUntilVisible(
        notice,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(notice, findsOneWidget);
    },
  );

  testWidgets('PROF-2 a new name is saved, a blank one is refused', (
    tester,
  ) async {
    await pumpProfile(tester);
    await openRow(tester, 'Edit profile');
    await tester.enterText(find.byType(TextFormField), '  ');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter your name.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Kenji');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(repo.calls.last, 'updateProfile Kenji null');
    expect(find.text('Profile updated'), findsOneWidget);
  });

  testWidgets('PROF-3 PROF-10 the link is sent once, even with two taps', (
    tester,
  ) async {
    await pumpProfile(tester);
    repo.gate = Completer();
    await tester.tap(find.text('Send link'));
    await tester.pump();
    await tester.tap(find.byType(OutlinedButton));
    repo.gate!.complete();
    await tester.pumpAndSettle();
    expect(repo.calls, ['refresh', 'sendVerificationEmail']);
    expect(find.textContaining('We sent a link to'), findsOneWidget);
  });

  testWidgets('PROF-4 weak and mismatched passwords are explained', (
    tester,
  ) async {
    await pumpProfile(tester);
    await openRow(tester, 'Update password');
    final button = find.widgetWithText(ElevatedButton, 'Update password');
    await tester.enterText(find.byType(TextFormField).first, 'short1');
    await tester.enterText(find.byType(TextFormField).last, 'other');
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.textContaining('Use at least 8 characters'), findsNWidgets(2));
    expect(find.text("The passwords don't match."), findsOneWidget);
    expect(repo.calls, ['refresh']);
  });

  testWidgets('PROF-6 asks for the password, then finishes by itself', (
    tester,
  ) async {
    await pumpProfile(tester);
    await openRow(tester, 'Update password');
    await tester.enterText(find.byType(TextFormField).first, 'newpass123');
    await tester.enterText(find.byType(TextFormField).last, 'newpass123');
    repo.failures.addAll(const [
      AuthFailure('', code: 'requires-recent-login'),
      AuthFailure('Wrong email or password.', code: 'wrong-password'),
    ]);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Update password'));
    await tester.pumpAndSettle();
    expect(find.text("Confirm it's you"), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).last, 'wrong');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Wrong email or password.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).last, 'right');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(repo.calls.skip(1), [
      'updatePassword newpass123',
      'reauthenticate wrong',
      'reauthenticate right',
      'updatePassword newpass123',
    ]);
    expect(find.text('Password updated'), findsOneWidget);
  });

  testWidgets('PROF-5 the same email is refused, a new one gets a link', (
    tester,
  ) async {
    await pumpProfile(tester);
    await openRow(tester, 'Update email');
    final button = find.widgetWithText(ElevatedButton, 'Send link');
    await tester.enterText(find.byType(TextFormField), 'KEN@test.com');
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text("That's already your email."), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'new@test.com');
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(repo.calls.last, 'updateEmail new@test.com');
    expect(find.textContaining('Check new@test.com'), findsOneWidget);
  });

  testWidgets('PROF-7 Google-only accounts have no password or email rows', (
    tester,
  ) async {
    await pumpProfile(tester, user: _googleOnly);
    expect(find.text('Edit profile'), findsOneWidget);
    expect(find.text('Update password'), findsNothing);
    expect(find.text('Update email'), findsNothing);
  });

  testWidgets('PROF-8 deleting needs the password and the whole slide', (
    tester,
  ) async {
    await pumpProfile(tester);
    await openRow(tester, 'Delete account');
    await slide(tester);
    await tester.pumpAndSettle();
    expect(find.text('Please enter your password.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'secret');
    await tester.drag(
      find.byIcon(Icons.chevron_right).last,
      const Offset(100, 0),
    );
    await tester.pumpAndSettle();
    expect(repo.calls, ['refresh']);

    await slide(tester);
    await tester.pumpAndSettle();
    expect(repo.calls.last, 'deleteAccount secret');
    expect(find.text('Your account was deleted'), findsOneWidget);
  });

  testWidgets('PROF-9 PROF-13 a failed delete says why and can be retried', (
    tester,
  ) async {
    await pumpProfile(tester);
    await openRow(tester, 'Delete account');
    await tester.enterText(find.byType(TextFormField), 'wrong');
    repo.failures.add(const AuthFailure('Wrong email or password.'));
    await slide(tester);
    await tester.pumpAndSettle();
    expect(find.text('Wrong email or password.'), findsOneWidget);
    expect(find.text('Your account was deleted'), findsNothing);

    await slide(tester);
    await tester.pumpAndSettle();
    expect(find.text('Your account was deleted'), findsOneWidget);
  });

  testWidgets('PROF-9 closing the Google picker deletes nothing', (
    tester,
  ) async {
    await pumpProfile(tester, user: _googleOnly);
    repo.isPickerClosed = true;
    await openRow(tester, 'Delete account');
    expect(find.byType(TextFormField), findsNothing);
    await slide(tester);
    await tester.pumpAndSettle();
    expect(repo.calls.last, 'deleteAccount null');
    expect(find.text('Your account was deleted'), findsNothing);
    expect(find.text('Slide to delete'), findsOneWidget);
  });

  testWidgets('PROF-1 fits 320 dp with the largest text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpProfile(tester, scale: 2);
    for (final row in [
      'Edit profile',
      'Update password',
      'Update email',
      'Delete account',
    ]) {
      await openRow(tester, row);
      expect(tester.takeException(), isNull, reason: row);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('PROF-8 the keyboard never covers the password field', (
    tester,
  ) async {
    for (final size in const [Size(320, 569), Size(800, 360)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpProfile(tester);
      await openRow(tester, 'Delete account');
      final keyboard = size.height * .5;
      await tester.showKeyboard(find.byType(TextFormField));
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(EditableText)).bottom,
        lessThanOrEqualTo(size.height - keyboard),
        reason: '$size',
      );
      tester.view.resetViewInsets();
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('PROF-11 PLAY-4 PLAY-5 the drawer: guests have no profile', (
    tester,
  ) async {
    var opened = 0;
    Future<void> pumpDrawer(VoidCallback? onOpenProfile) => tester.pumpWidget(
      MaterialApp(
        theme: darkMode,
        home: Scaffold(
          body: HomeDrawer(
            selected: 0,
            name: 'Ken',
            email: 'ken@test.com',
            onSelect: (_) {},
            onSignOut: () {},
            onSignIn: onOpenProfile == null ? () {} : null,
            onOpenProfile: onOpenProfile,
          ),
        ),
      ),
    );

    await pumpDrawer(null);
    await tester.tap(find.text('Ken'));
    expect(opened, 0);
    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('Terms'), findsOneWidget);
    expect(find.textContaining('Unofficial fan app'), findsOneWidget);
    expect(find.textContaining('ages 18 and over'), findsOneWidget); // PLAY-7

    await pumpDrawer(() => opened++);
    await tester.tap(find.text('Ken'));
    expect(opened, 1);
  });
}
