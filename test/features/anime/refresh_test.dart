import 'package:denuanime/features/anime/data/request/search_anime_request.dart';
import 'package:denuanime/features/anime/domain/cubits/anime_cubit.dart';
import 'package:denuanime/features/anime/domain/cubits/favorite_cubit.dart';
import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/common/entities/paginated_result_model.dart';
import 'package:denuanime/features/anime/domain/repositories/anime_repo.dart';
import 'package:denuanime/features/anime/presentation/anime_explore_view.dart';
import 'package:denuanime/features/auth/domain/cubits/auth_cubit.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_auth_repo.dart';
import 'fake_favorites_repo.dart';

/// 20 anime per page. [isOffline] makes every call fail.
class _PagesRepo extends FakeFavoritesRepo {
  bool isOffline = false;
  final pages = <int?>[];

  @override
  Future<PaginatedResultModel<AnimeDetailsModel>> searchAnime(
    SearchAnimeRequest request, {
    bool refresh = false,
  }) async {
    pages.add(request.page);
    if (isOffline) throw Exception('offline');
    final page = request.page ?? 1;
    return PaginatedResultModel(
      items: [
        for (var i = 0; i < 20; i++)
          AnimeDetailsModel(mal_id: page * 100 + i, title: 'Anime $page-$i'),
      ],
      currentPage: page,
      hasNextPage: true,
    );
  }
}

void main() {
  List<AnimeDetailsModel>? shown(AnimeCubit cubit) =>
      switch (cubit.state.animes) {
        AsyncData(:final value) => value,
        _ => null,
      };

  test('APP-29 a failed refresh keeps every page already loaded', () async {
    final repo = _PagesRepo();
    final cubit = AnimeCubit(animeRepo: repo);
    addTearDown(cubit.close);
    const request = SearchAnimeRequest();
    expect(await cubit.searchAnime(request), isNull);
    await cubit.loadMoreAnime();
    expect(shown(cubit), hasLength(40));

    repo.isOffline = true;
    final refreshing = cubit.searchAnime(request, refresh: true);
    expect(shown(cubit), hasLength(40));
    expect(await refreshing, isNotNull);
    expect(shown(cubit), hasLength(40));

    // and scrolling goes on from page 3
    repo.isOffline = false;
    await cubit.loadMoreAnime();
    expect(repo.pages.last, 3);
    expect(shown(cubit), hasLength(60));

    await cubit.searchAnime(request, refresh: true);
    expect(shown(cubit), hasLength(20));
  });

  test(
    'APP-29 a first load or a new search that fails shows the error',
    () async {
      final repo = _PagesRepo();
      final cubit = AnimeCubit(animeRepo: repo);
      addTearDown(cubit.close);
      await cubit.searchAnime(const SearchAnimeRequest());
      repo.isOffline = true;
      await cubit.searchAnime(const SearchAnimeRequest(q: 'x'));
      expect(cubit.state.animes, isA<AsyncFailure<List<AnimeDetailsModel>>>());
    },
  );

  testWidgets('APP-30 a later page that fails offers Retry and stops asking', (
    tester,
  ) async {
    final repo = _PagesRepo();
    final favorites = FavoriteCubit(animeRepo: repo);
    final auth = AuthCubit(authRepo: FakeAuthRepo(testUser));
    addTearDown(favorites.close);
    addTearDown(auth.close);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AnimeCubit(animeRepo: repo)),
          BlocProvider.value(value: favorites),
          BlocProvider.value(value: auth),
        ],
        child: RepositoryProvider<AnimeRepo>.value(
          value: repo,
          child: MaterialApp(theme: darkMode, home: const AnimeExploreView()),
        ),
      ),
    );
    await tester.pump();
    repo.isOffline = true;
    for (var i = 0; i < 12; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.pump(const Duration(seconds: 1));
    expect(repo.pages, [1, 2]);
    expect(find.text('Retry'), findsOneWidget);

    repo.isOffline = false;
    await tester.tap(find.text('Retry'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(repo.pages, [1, 2, 2]);
    expect(find.text('Retry'), findsNothing);
  });
}
