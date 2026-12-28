import 'dart:async';

import 'package:denuanime/features/auth/data/datasource/auth_firbase_datasource.dart';
import 'package:denuanime/features/auth/data/email_auth_error.dart';
import 'package:denuanime/features/auth/data/repositories/auth_firebase_repo_impl.dart';
import 'package:denuanime/features/auth/domain/cubits/auth_cubit.dart';
import 'package:denuanime/features/auth/presentation/views/landing_view.dart';
import 'package:denuanime/features/auth/presentation/views/login_view.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/core/error_message.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_auth_repo.dart';

class _ResetRepo extends FakeAuthRepo {
  final resets = <String>[];
  Completer<void>? pending;
  _ResetRepo() : super(null);

  @override
  Future<void> sendPasswordReset(String email) async {
    resets.add(email);
    await pending?.future;
  }
}

class _RealResetRepo extends FakeAuthRepo {
  _RealResetRepo() : super(null);

  @override
  Future<void> sendPasswordReset(String email) =>
      AuthFirebaseRepoImpl(_UnknownEmailDatasource()).sendPasswordReset(email);
}

class _UnknownEmailDatasource extends Fake implements AuthFirebaseDatasource {
  @override
  Future<void> sendPasswordReset(String email) async =>
      throw FirebaseAuthException(code: 'user-not-found');
}

void main() {
  test('AUTH-12 an email without an account gets the same answer', () async {
    final cubit = AuthCubit(authRepo: _RealResetRepo());
    addTearDown(cubit.close);
    expect(await cubit.sendPasswordReset('nobody@test.com'), isTrue);
  });

  test('AUTH-11 sign-in errors are friendly, never raw in release', () {
    String text(String code) => emailAuthErrorMessage(
      FirebaseAuthException(code: code, message: 'RAW'),
      showDetails: false,
    );
    expect(text('invalid-credential'), EmailAuthErrorText.wrongCredentials);
    expect(text('user-not-found'), text('wrong-password'));
    expect(text('network-request-failed'), ErrorText.offline);
    for (final message in [
      'An internal error has occurred. [ Failed to connect to www.googleapis.com ]',
      'I/O error during system call, Software caused connection abort',
    ]) {
      expect(
        emailAuthErrorMessage(
          FirebaseAuthException(code: 'unknown', message: message),
        ),
        ErrorText.offline,
      );
    }
    expect(text('internal-error'), EmailAuthErrorText.generic);
  });

  testWidgets('AUTH-12 Forgot password sends the link to the typed email', (
    tester,
  ) async {
    final repo = _ResetRepo();
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => AuthCubit(authRepo: repo),
        child: MaterialApp(theme: darkMode, home: const LoginView()),
      ),
    );
    final button = find.text('Forgot password?');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Please enter your email.'), findsOneWidget);
    expect(repo.resets, isEmpty);

    await tester.enterText(find.byType(TextFormField).first, 'ken@test.com');
    repo.pending = Completer<void>();
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    // its own loading text; "Sign in" must not look busy
    expect(find.text('Sending link...'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    repo.pending!.complete();
    await tester.pumpAndSettle();
    expect(repo.resets, ['ken@test.com']);
    expect(find.textContaining('we sent it a link'), findsOneWidget);
  });

  testWidgets('APP-20 the welcome page fits a short phone with large text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 520);
    tester.view.padding = const FakeViewPadding(bottom: 48);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(theme: darkMode, home: const LandingView()),
    );
    await tester.ensureVisible(find.text('Register'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getBottomLeft(find.text('Register')).dy, lessThan(472));
  });
}
