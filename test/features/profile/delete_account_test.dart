// The fakes only have the members the code uses; anything else throws.
// ignore_for_file: subtype_of_sealed_class
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:denuanime/features/auth/data/datasource/auth_firbase_datasource.dart';
import 'package:denuanime/features/auth/domain/entities/auth_failure.dart';
import 'package:denuanime/features/profile/data/profile_photo_store.dart';
import 'package:denuanime/features/profile/data/repositories/profile_firebase_repo_impl.dart';
import 'package:denuanime/utils/core/offline_data.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';

typedef _Json = Map<String, dynamic>;

class _User extends Fake implements User {
  final List<String> calls;
  FirebaseAuthException? reauthError;
  FirebaseAuthException? reloadError;
  Completer<void>? deleteGate;

  _User(this.calls);

  @override
  String get uid => 'me';
  @override
  String? get email => 'me@test.com';
  @override
  List<UserInfo> get providerData => [];
  @override
  Future<UserCredential> reauthenticateWithCredential(
    AuthCredential credential,
  ) async {
    calls.add('reauth');
    if (reauthError != null) throw reauthError!;
    return _Credential();
  }

  @override
  Future<void> reload() async {
    calls.add('reload');
    if (reloadError != null) throw reloadError!;
  }

  @override
  Future<void> delete() async {
    calls.add('delete account');
    await deleteGate?.future;
  }
}

class _Credential extends Fake implements UserCredential {}

class _Auth extends Fake implements FirebaseAuth {
  @override
  final _User currentUser;
  _Auth(this.currentUser);
  @override
  Future<void> signOut() async => currentUser.calls.add('sign out');
}

class _Google extends Fake implements GoogleSignIn {}

class _Store extends Fake implements FirebaseFirestore {
  final List<String> calls;
  final Map<String, int> sizes;
  bool isReadStuck = false;
  bool isWriteStuck = false;

  _Store(this.calls, this.sizes);

  @override
  CollectionReference<_Json> collection(String path) => _Collection(this, path);
  @override
  WriteBatch batch() => _Batch(this);
}

class _Collection extends Fake implements CollectionReference<_Json> {
  final _Store store;
  @override
  final String path;
  _Collection(this.store, this.path);

  @override
  DocumentReference<_Json> doc([String? id]) => _Doc(store, '$path/$id');

  @override
  Query<_Json> where(
    Object field, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  }) => _Collection(store, '$path[$field=$isEqualTo]');

  @override
  Future<QuerySnapshot<_Json>> get([GetOptions? options]) {
    store.calls.add('read $path ${options?.source.name}');
    if (store.isReadStuck) return Completer<Never>().future;
    return Future.value(_Snapshot(store, path));
  }
}

class _Doc extends Fake implements DocumentReference<_Json> {
  final _Store store;
  @override
  final String path;
  _Doc(this.store, this.path);
  @override
  CollectionReference<_Json> collection(String name) =>
      _Collection(store, '$path/$name');
}

class _Snapshot extends Fake implements QuerySnapshot<_Json> {
  final _Store store;
  final String path;
  _Snapshot(this.store, this.path);
  @override
  List<QueryDocumentSnapshot<_Json>> get docs => [
    for (var i = 0; i < (store.sizes[path] ?? 0); i++)
      _DocSnapshot(_Doc(store, '$path/$i')),
  ];
}

class _DocSnapshot extends Fake implements QueryDocumentSnapshot<_Json> {
  @override
  final DocumentReference<_Json> reference;
  _DocSnapshot(this.reference);
}

class _Batch extends Fake implements WriteBatch {
  final _Store store;
  int count = 0;
  _Batch(this.store);
  @override
  void delete(DocumentReference<Object?> document) => count++;
  @override
  Future<void> commit() {
    store.calls.add('commit $count');
    return store.isWriteStuck ? Completer<Never>().future : Future.value();
  }
}

class _Photos extends Fake implements ProfilePhotoStore {
  final List<String> calls;
  _Photos(this.calls);
  @override
  Future<void> deleteAll({required String uid, String? keep}) async =>
      calls.add('clean phone');
}

class _Offline extends Fake implements OfflineData {
  final List<String> calls;
  _Offline(this.calls);
  @override
  Future<void> clearOnNextStart() async => calls.add('clear offline copy');
}

void main() {
  late List<String> calls;
  late _User user;
  late _Store store;
  late ProfileFirebaseRepoImpl repo;

  setUp(() {
    calls = [];
    user = _User(calls);
    store = _Store(calls, {
      'users/me/favorites': 2,
      'recents[userId=me]': 1200,
    });
    repo = ProfileFirebaseRepoImpl(
      AuthFirebaseDatasource(_Auth(user), _Google()),
      store,
      photos: _Photos(calls),
      offlineData: _Offline(calls),
    );
  });

  test('PROF-9 deletes the lists, then the account, then the phone', () async {
    expect(await repo.deleteAccount(password: 'right'), isTrue);
    expect(calls, [
      'reauth',
      'read users/me/favorites server',
      'read recents[userId=me] server',
      'commit 500',
      'commit 500',
      'commit 202',
      'delete account',
      'clean phone',
      'clear offline copy',
    ]);
  });

  test('PROF-9 a wrong password deletes nothing', () async {
    user.reauthError = FirebaseAuthException(code: 'invalid-credential');
    await expectLater(
      repo.deleteAccount(password: 'wrong'),
      throwsA(
        isA<AuthFailure>().having(
          (e) => e.message,
          'message',
          'Wrong password.',
        ),
      ),
    );
    expect(calls, ['reauth', 'reload']);
  });

  testWidgets('PROF-13 a lost connection says so within 15 seconds', (
    tester,
  ) async {
    Future<String?> deleteFor15Seconds() async {
      String? message;
      unawaited(
        repo
            .deleteAccount(password: 'right')
            .then<void>(
              (_) {},
              onError: (Object e) => message = (e as AuthFailure).message,
            ),
      );
      await tester.pump(const Duration(seconds: 15));
      await tester.pump();
      return message;
    }

    store.isReadStuck = true;
    expect(await deleteFor15Seconds(), ProfileFirebaseRepoImpl.connectionLost);
    store
      ..isReadStuck = false
      ..isWriteStuck = true;
    expect(await deleteFor15Seconds(), ProfileFirebaseRepoImpl.connectionLost);
    expect(calls, isNot(contains('delete account')));
  });

  testWidgets('PROF-13 a late answer still cleans the phone', (tester) async {
    user.deleteGate = Completer();
    unawaited(
      repo
          .deleteAccount(password: 'right')
          .then<void>((_) {}, onError: (Object _) {}),
    );
    await tester.pump(const Duration(seconds: 15));
    expect(calls.last, 'delete account');
    user.deleteGate!.complete();
    await tester.pump();
    expect(calls, containsAll(['clean phone', 'clear offline copy']));
  });

  test('PROF-13 retrying after a lost answer finishes the clean-up', () async {
    user
      ..reauthError = FirebaseAuthException(code: 'invalid-credential')
      ..reloadError = FirebaseAuthException(code: 'user-not-found');
    expect(await repo.deleteAccount(password: 'right'), isTrue);
    expect(calls, [
      'reauth',
      'reload',
      'clean phone',
      'clear offline copy',
      'sign out',
    ]);
  });
}
