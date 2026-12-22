import 'dart:async';

import 'package:denuanime/features/auth/data/datasource/auth_firbase_datasource.dart';
import 'package:denuanime/features/auth/data/google_sign_in_error.dart';
import 'package:denuanime/features/auth/data/repositories/auth_firebase_repo_impl.dart';
import 'package:denuanime/features/auth/domain/cubits/auth_cubit.dart';
import 'package:denuanime/features/auth/domain/cubits/auth_state.dart';
import 'package:denuanime/features/auth/domain/entities/app_user_model.dart';
import 'package:denuanime/features/auth/domain/entities/auth_failure.dart';
import 'package:denuanime/features/auth/domain/repositories/auth_repo.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:denuanime/utils/core/error_message.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';

//? ============ fakes: only the members the code uses; anything else throws
class _FakeAccount extends Fake implements GoogleSignInAccount {
  @override
  GoogleSignInAuthentication get authentication =>
      const GoogleSignInAuthentication(idToken: 'id-token');
}

class _FakeGoogle extends Fake implements GoogleSignIn {
  final List<String> calls;
  Object? initError;
  Object? authenticateError;
  Object? signOutError;

  _FakeGoogle(this.calls);

  @override
  Future<void> initialize({
    String? clientId,
    String? serverClientId,
    String? nonce,
    String? hostedDomain,
  }) async {
    calls.add('google.initialize');
    if (initError != null) throw initError!;
  }

  @override
  Future<GoogleSignInAccount> authenticate({
    List<String> scopeHint = const [],
  }) async {
    calls.add('google.authenticate');
    if (authenticateError != null) throw authenticateError!;
    return _FakeAccount();
  }

  @override
  Future<void> signOut() async {
    calls.add('google.signOut');
    if (signOutError != null) throw signOutError!;
  }
}

class _FakeUserInfo extends Fake implements UserInfo {
  @override
  String get providerId => 'google.com';
  @override
  String? get photoURL => 'https://example.com/google.png';
}

class _FakeUser extends Fake implements User {
  @override
  final String? photoURL;
  @override
  final List<UserInfo> providerData;

  _FakeUser({this.photoURL, this.providerData = const []});

  @override
  String get uid => 'uid-1';
  @override
  String? get email => 'ken@example.com';
  @override
  String? get displayName => 'Ken';
  @override
  bool get emailVerified => true;
}

class _FakeCredential extends Fake implements UserCredential {
  @override
  final User? user;
  _FakeCredential(this.user);
}

class _FakeAuth extends Fake implements FirebaseAuth {
  final List<String> calls;
  User user = _FakeUser(photoURL: 'https://example.com/me.png');
  Object? error;
  AuthCredential? usedCredential;

  _FakeAuth(this.calls);

  @override
  Future<UserCredential> signInWithCredential(AuthCredential credential) async {
    calls.add('firebase.signIn');
    usedCredential = credential;
    if (error != null) throw error!;
    return _FakeCredential(user);
  }

  @override
  Future<void> signOut() async => calls.add('firebase.signOut');
}

class _FakeRepo extends Fake implements AuthRepo {
  int googleCalls = 0;
  Completer<AppUserModel?> google = Completer();

  @override
  Stream<AppUserModel?> authStateChanges() => const Stream.empty();

  @override
  Future<AppUserModel?> signInWithGoogle() {
    googleCalls++;
    return google.future;
  }
}

void main() {
  late List<String> calls;
  late _FakeGoogle google;
  late _FakeAuth auth;
  late AuthFirebaseRepoImpl repo;

  setUp(() {
    calls = [];
    google = _FakeGoogle(calls);
    auth = _FakeAuth(calls);
    repo = AuthFirebaseRepoImpl(AuthFirebaseDatasource(auth, google));
  });

  group('AuthFirebaseRepoImpl', () {
    test('AUTH-1 the chosen Google account signs in to Firebase', () async {
      final user = await repo.signInWithGoogle();

      expect(user?.uid, 'uid-1');
      expect(auth.usedCredential?.providerId, 'google.com');
      expect((auth.usedCredential! as OAuthCredential).idToken, 'id-token');
      expect(calls, [
        'google.initialize',
        'google.authenticate',
        'firebase.signIn',
      ]);
    });

    test('AUTH-1 Google is initialized only once', () async {
      await repo.signInWithGoogle();
      await repo.signOut();
      await repo.signInWithGoogle();

      expect(calls.where((c) => c == 'google.initialize'), hasLength(1));
    });

    test('AUTH-1 a failed initialize is tried again on the next tap', () async {
      google.initError = Exception('init');
      await expectLater(repo.signInWithGoogle(), throwsA(isA<AuthFailure>()));

      google.initError = null;
      expect(await repo.signInWithGoogle(), isNotNull);
    });

    test('AUTH-2 the user has the name, email and photo from Google', () async {
      final user = await repo.signInWithGoogle();

      expect(user?.name, 'Ken');
      expect(user?.email, 'ken@example.com');
      expect(user?.photo, 'https://example.com/me.png');
    });

    test('AUTH-3 closing the picker returns null, not an error', () async {
      google.authenticateError = const GoogleSignInException(
        code: GoogleSignInExceptionCode.canceled,
      );

      expect(await repo.signInWithGoogle(), isNull);
      expect(calls, isNot(contains('firebase.signIn')));
    });

    test('AUTH-5 other Google errors become an AuthFailure', () async {
      google.authenticateError = const GoogleSignInException(
        code: GoogleSignInExceptionCode.clientConfigurationError,
      );

      await expectLater(repo.signInWithGoogle(), throwsA(isA<AuthFailure>()));
    });

    test('AUTH-5 AUTH-7 a blocked email carries the friendly text', () async {
      auth.error = FirebaseAuthException(
        code: 'account-exists-with-different-credential',
        message: 'raw',
      );

      await expectLater(
        repo.signInWithGoogle(),
        throwsA(
          isA<AuthFailure>().having(
            (e) => e.message,
            'message',
            GoogleSignInErrorText.usePassword,
          ),
        ),
      );
    });

    test('AUTH-5 a Firebase error forgets the picked Google account', () async {
      auth.error = FirebaseAuthException(code: 'network-request-failed');

      await expectLater(repo.signInWithGoogle(), throwsA(isA<AuthFailure>()));
      expect(calls.last, 'google.signOut');
    });

    test('AUTH-6 signing out signs out of Google and Firebase', () async {
      await repo.signOut();

      expect(calls, [
        'google.initialize',
        'google.signOut',
        'firebase.signOut',
      ]);
    });

    test('AUTH-6 a Google error does not block the app sign-out', () async {
      google.signOutError = Exception('google');
      await repo.signOut();

      expect(calls.last, 'firebase.signOut');
    });

    test('AUTH-10 no account photo falls back to the Google one', () async {
      auth.user = _FakeUser(providerData: [_FakeUserInfo()]);
      final user = await repo.signInWithGoogle();

      expect(user?.photo, 'https://example.com/google.png');
    });
  });

  group('AUTH-5 release error text', () {
    String text(Object error) =>
        googleSignInErrorMessage(error, showDetails: false);

    test('AUTH-5 offline gets the offline line', () {
      final error = FirebaseAuthException(code: 'network-request-failed');
      expect(text(error), ErrorText.offline);
    });

    test('AUTH-5 unknown errors show no raw text', () {
      expect(text(Exception('raw secret')), GoogleSignInErrorText.generic);
      expect(
        text(FirebaseAuthException(code: 'internal-error', message: 'raw')),
        GoogleSignInErrorText.generic,
      );
    });

    test('AUTH-7 a blocked same-email account points to the password', () {
      final error = FirebaseAuthException(
        code: 'account-exists-with-different-credential',
      );
      expect(text(error), GoogleSignInErrorText.usePassword);
      expect(
        googleSignInErrorMessage(error, showDetails: true),
        GoogleSignInErrorText.usePassword,
      );
    });
  });

  group('AuthCubit', () {
    late _FakeRepo fakeRepo;
    late AuthCubit cubit;

    setUp(() {
      fakeRepo = _FakeRepo();
      cubit = AuthCubit(authRepo: fakeRepo);
    });
    tearDown(() => cubit.close());

    test('AUTH-3 closing the picker goes back to idle', () async {
      final states = <AuthState>[];
      final subscription = cubit.stream.listen(states.add);
      fakeRepo.google.complete(null);
      await cubit.signInWithGoogle();
      await pumpEventQueue();
      await subscription.cancel();

      expect(states.map((s) => s.submission), [
        isA<AsyncLoading<void>>(),
        isA<AsyncIdle<void>>(),
      ]);
    });

    test('AUTH-4 a second tap while signing in does nothing', () async {
      final first = cubit.signInWithGoogle();
      await cubit.signInWithGoogle();
      expect(fakeRepo.googleCalls, 1);

      fakeRepo.google.complete(null);
      await first;
    });

    test('AUTH-5 a failure shows its message', () async {
      fakeRepo.google.completeError(const AuthFailure('friendly'));
      await cubit.signInWithGoogle();

      final submission = cubit.state.submission;
      expect(submission, isA<AsyncFailure<void>>());
      expect((submission as AsyncFailure<void>).message, 'friendly');
    });
  });
}
