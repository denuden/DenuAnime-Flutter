import 'dart:async';

import 'package:denuanime/features/anime/domain/cubits/recents_cubit.dart';
import 'package:denuanime/features/anime/domain/entities/recent_anime_model.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_recents_repo.dart';

void main() {
  late FakeRecentsRepo repo;
  late RecentsCubit cubit;

  setUp(() {
    repo = FakeRecentsRepo();
    cubit = RecentsCubit(animeRepo: repo);
  });

  tearDown(() async {
    await cubit.close();
    await repo.close();
  });

  List<int> ids() => switch (cubit.state.recents) {
    AsyncData(:final value) => [for (final anime in value) anime.mal_id],
    _ => fail('no recents loaded: ${cubit.state.recents}'),
  };

  test('REC-2 a revisited anime moves to the top and is listed once', () {
    cubit.start();
    repo.sendLive(recentRange(1, 3));
    repo.sendLive([recent(3, minutesAgo: 0), ...recentRange(1, 2)]);
    expect(ids(), [3, 1, 2]);
  });

  test('REC-2 revisiting an anime from an older page lists it once', () async {
    repo.onPage = (_) async => recentRange(16, 20);
    cubit.start();
    repo.sendLive(recentRange(1, 15));
    await cubit.loadMore();
    repo.sendLive([recent(18, minutesAgo: 0), ...recentRange(1, 14)]);
    expect(ids(), [18, for (var id = 1; id <= 17; id++) id, 19, 20]);
  });

  test('REC-2 the server date replaces a later phone estimate', () {
    cubit.start();
    repo.sendLive([recent(1, minutesAgo: -60)]);
    repo.sendLive([recent(1, minutesAgo: 0)]);
    repo.sendLive([recent(2, minutesAgo: -1), recent(1, minutesAgo: 0)]);
    expect(ids(), [2, 1]);
  });

  test('REC-3 a new visit shows without a refresh, newest first', () {
    cubit.start();
    repo.sendLive(recentRange(1, 2));
    repo.sendLive([recent(9, minutesAgo: 0), ...recentRange(1, 2)]);
    expect(ids(), [9, 1, 2]);
  });

  test('REC-3 an anime pushed out of the live page stays listed', () {
    cubit.start();
    repo.sendLive(recentRange(1, 15));
    repo.sendLive([recent(99, minutesAgo: 0), ...recentRange(1, 14)]);
    expect(ids(), [99, for (var id = 1; id <= 15; id++) id]);
  });

  test('REC-3 more than a page of new visits at once leaves no hole', () {
    cubit.start();
    repo.sendLive(recentRange(31, 45));
    repo.sendLive(recentRange(1, 15));
    expect(ids(), [for (var id = 1; id <= 15; id++) id]);
    expect(cubit.state.hasNextPage, isTrue);
  });

  test('REC-4 a short first page means there is nothing more', () async {
    cubit.start();
    repo.sendLive(recentRange(1, 14));
    await cubit.loadMore();
    expect(cubit.state.hasNextPage, isFalse);
    expect(repo.pageRequests, isEmpty);
  });

  test('REC-4 older pages keep loading until a short one', () async {
    repo.onPage = (before) async =>
        before == recent(15, minutesAgo: 15).date_visited
        ? recentRange(16, 30)
        : recentRange(31, 33);
    cubit.start();
    repo.sendLive(recentRange(1, 15));
    await cubit.loadMore();
    expect(ids().length, 30);
    expect(cubit.state.hasNextPage, isTrue);
    await cubit.loadMore();
    expect(ids().length, 33);
    expect(cubit.state.hasNextPage, isFalse);
  });

  test('REC-4 a failed page can be tried again', () async {
    repo.onPage = (_) async => throw Exception('offline');
    cubit.start();
    repo.sendLive(recentRange(1, 15));
    await cubit.loadMore();
    expect(cubit.state.didLoadMoreFail, isTrue);
    expect(ids().length, 15);

    repo.onPage = (_) async => recentRange(16, 17);
    await cubit.loadMore();
    expect(cubit.state.didLoadMoreFail, isFalse);
    expect(ids().length, 17);
  });

  test(
    'REC-5 each page asks only for anime older than the loaded ones',
    () async {
      repo.onPage = (_) async => recentRange(16, 30);
      cubit.start();
      repo.sendLive(recentRange(1, 15));
      await cubit.loadMore();
      await cubit.loadMore();
      expect(repo.pageRequests, [
        recent(15, minutesAgo: 15).date_visited,
        recent(30, minutesAgo: 30).date_visited,
      ]);
      expect(repo.watchCalls, 1);
    },
  );

  test('REC-5 scrolling while a page loads does not ask twice', () async {
    final page = Completer<List<RecentAnimeModel>>();
    repo.onPage = (_) => page.future;
    cubit.start();
    repo.sendLive(recentRange(1, 15));
    final first = cubit.loadMore();
    await cubit.loadMore();
    page.complete(recentRange(16, 17));
    await first;
    expect(repo.pageRequests.length, 1);
  });

  test('REC-6 opening the page again keeps the same listener', () {
    cubit.start();
    repo.sendLive(recentRange(1, 3));
    cubit.start();
    expect(repo.watchCalls, 1);
    expect(ids(), [1, 2, 3]);
  });

  test('REC-11 a failed save does not throw', () async {
    repo.saveError = Exception('permission-denied');
    await expectLater(
      cubit.saveVisit(const RecentAnimeModel(mal_id: 1)),
      completes,
    );
  });

  test('REC-12 signing out clears the history and stops listening', () {
    cubit.start();
    repo.sendLive(recentRange(1, 3));
    cubit.stop();
    expect(cubit.state.recents, isA<AsyncIdle<List<RecentAnimeModel>>>());
    expect(repo.isWatched, isFalse);
  });

  test('REC-12 an older page arriving after sign-out is dropped', () async {
    final page = Completer<List<RecentAnimeModel>>();
    repo.onPage = (_) => page.future;
    cubit.start();
    repo.sendLive(recentRange(1, 15));
    final loading = cubit.loadMore();
    cubit.stop();
    page.complete(recentRange(16, 30));
    await loading;
    expect(cubit.state.recents, isA<AsyncIdle<List<RecentAnimeModel>>>());
  });

  test('REC-4 the first page and older pages ask for 15', () async {
    cubit.start();
    repo.sendLive(recentRange(1, 15));
    await cubit.loadMore();
    expect(repo.limits, [15, 15]);
  });

  test('REC-14 an empty cache keeps loading until the server answers', () {
    cubit.start();
    repo.sendLive([], isFromCache: true);
    expect(cubit.state.recents, isA<AsyncLoading<List<RecentAnimeModel>>>());
    expect(cubit.state.isSyncing, isTrue);

    repo.sendLive([]);
    expect(ids(), isEmpty);
    expect(cubit.state.isSyncing, isFalse);
  });

  test(
    'REC-14 cached anime show, but older pages wait for the server',
    () async {
      cubit.start();
      repo.sendLive(recentRange(1, 15), isFromCache: true);
      await cubit.loadMore();
      expect(ids().length, 15);
      expect(cubit.state.isSyncing, isTrue);
      expect(repo.pageRequests, isEmpty);

      repo.sendLive(recentRange(1, 15));
      expect(cubit.state.isSyncing, isFalse);
      expect(cubit.state.hasNextPage, isTrue);
    },
  );

  test(
    'REC-14 old cached anime leave no hole after the server answers',
    () async {
      cubit.start();
      repo.sendLive(recentRange(40, 42), isFromCache: true);
      repo.sendLive(recentRange(1, 15));
      expect(ids(), [for (var id = 1; id <= 15; id++) id]);
      await cubit.loadMore();
      expect(repo.pageRequests, [recent(15, minutesAgo: 15).date_visited]);
    },
  );

  test('REC-14 going offline later keeps the loaded pages', () async {
    repo.onPage = (_) async => recentRange(16, 20);
    cubit.start();
    repo.sendLive(recentRange(1, 15));
    await cubit.loadMore();
    repo.sendLive(recentRange(1, 15), isFromCache: true);
    repo.sendLive(recentRange(1, 15));
    expect(ids().length, 20);
    expect(cubit.state.isSyncing, isFalse);
  });

  test('REC-3 fifteen visits waiting offline keep the older pages', () async {
    // a new guess at the date each time the list arrives
    List<RecentAnimeModel> pending(int from, int second) => [
      for (var i = 0; i < 15; i++)
        RecentAnimeModel(
          mal_id: from + i,
          date_visited: baseDate.add(Duration(seconds: second, minutes: -i)),
          isPending: true,
        ),
    ];
    repo.onPage = (_) async => recentRange(116, 120);
    cubit.start();
    repo.sendLive(recentRange(101, 115));
    await cubit.loadMore();
    for (var newest = 14; newest >= 1; newest--) {
      repo.sendLive(
        [
          ...pending(newest, 0).take(15 - newest + 1),
          ...recentRange(101, 115),
        ].take(15).toList(),
      );
    }
    repo.sendLive(pending(1, 5));
    repo.sendLive(pending(1, 10));
    expect(ids(), containsAll([1, 15, 101, 120]));
  });

  test('REC-3 visits waiting offline keep the newest first', () {
    final animes = RecentAnimeModel.listFromFirebase([
      for (var id = 1; id <= 3; id++) {'mal_id': id, 'date_visited': null},
    ]);
    cubit.start();
    repo.sendLive([]);
    repo.sendLive(animes);
    expect(ids(), [1, 2, 3]);
    expect(animes.every((anime) => anime.isPending), isTrue);
  });
}
