import 'dart:async';

import 'package:denuanime/features/auth/domain/cubits/auth_cubit.dart';
import 'package:denuanime/features/auth/domain/entities/app_user_model.dart';
import 'package:denuanime/features/auth/domain/repositories/auth_repo.dart';
import 'package:denuanime/features/auth/presentation/common/google_sign_in_button.dart';
import 'package:denuanime/features/auth/presentation/views/login_view.dart';
import 'package:denuanime/features/auth/presentation/views/register_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRepo extends Fake implements AuthRepo {
  int googleCalls = 0;
  final Completer<AppUserModel?> google = Completer();

  @override
  Stream<AppUserModel?> authStateChanges() => const Stream.empty();

  @override
  Future<AppUserModel?> signInWithGoogle() {
    googleCalls++;
    return google.future;
  }
}

void main() {
  for (final (name, view) in [
    ('Sign In', const LoginView()),
    ('Register', const RegisterView()),
  ]) {
    testWidgets('AUTH-1 AUTH-4 $name: Google button starts one sign-in and '
        'both buttons are off while it runs', (tester) async {
      final repo = _FakeRepo();
      final cubit = AuthCubit(authRepo: repo);
      addTearDown(cubit.close);
      await tester.pumpWidget(
        BlocProvider.value(
          value: cubit,
          child: MaterialApp(home: view),
        ),
      );

      InkWell googleInk() => tester.widget<InkWell>(
        find.descendant(
          of: find.byType(GoogleSignInButton),
          matching: find.byType(InkWell),
        ),
      );
      ElevatedButton emailButton() =>
          tester.widget<ElevatedButton>(find.byType(ElevatedButton));

      await tester.ensureVisible(find.byType(GoogleSignInButton));
      await tester.tap(find.byType(GoogleSignInButton));
      await tester.pump();

      expect(repo.googleCalls, 1);
      expect(googleInk().onTap, isNull);
      expect(emailButton().onPressed, isNull);
      // the spinner is on the tapped button only
      expect(
        find.descendant(
          of: find.byType(GoogleSignInButton),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // closing the picker turns both back on, with no message (AUTH-3)
      repo.google.complete(null);
      await tester.pump();
      await tester.pump();

      expect(googleInk().onTap, isNotNull);
      expect(emailButton().onPressed, isNotNull);
      expect(find.byType(SnackBar), findsNothing);
    });
  }
}
