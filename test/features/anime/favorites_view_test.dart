import 'dart:async';

import 'package:denuanime/features/anime/data/request/favorite_anime_request.dart';
import 'package:denuanime/features/anime/domain/cubits/favorite_cubit.dart';
import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/anime/domain/entities/exception/add_favorite_exception.dart';
import 'package:denuanime/features/anime/domain/repositories/anime_repo.dart';
import 'package:denuanime/features/anime/presentation/anime_details_view.dart';
import 'package:denuanime/features/anime/presentation/anime_favorites_view.dart';
import 'package:denuanime/features/anime/presentation/common/anime_favorite_button.dart';
import 'package:denuanime/features/anime/presentation/common/anime_grid_item.dart';
import 'package:denuanime/features/anime/domain/cubits/recents_cubit.dart';
import 'package:denuanime/features/auth/domain/cubits/auth_cubit.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_auth_repo.dart';
import 'fake_favorites_repo.dart';

void main() {
  late FakeFavoritesRepo repo;

  Future<void> pumpFavorites(
    WidgetTester tester, {
    Size size = const Size(400, 800),
    double textScale = 1,
    int count = 3,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    repo = FakeFavoritesRepo();
    final auth = AuthCubit(authRepo: FakeAuthRepo(testUser));
    final favorites = FavoriteCubit(animeRepo: repo)..start();
    addTearDown(auth.close);
    addTearDown(favorites.close);
    await tester.pump();
    await tester.pumpWidget(
      RepositoryProvider<AnimeRepo>.value(
        value: repo,
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: auth),
            BlocProvider.value(value: favorites),
            BlocProvider(create: (_) => RecentsCubit(animeRepo: repo)),
          ],
          child: MaterialApp(
            theme: darkMode,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: AnimeFavoritesView(onOpenMenu: () {}),
          ),
        ),
      ),
    );
    repo.favorites.add([
      for (var id = 1; id <= count; id++)
        AnimeDetailsModel(
          mal_id: id,
          title: 'A rather long anime title number $id',
          season: 'winter',
          year: 2026,
          score: 9.2,
          watch_state: 'unfinished',
        ),
    ]);
    await tester.pumpAndSettle();
  }

  testWidgets('APP-19 tapping a row in the list opens its details', (
    tester,
  ) async {
    await pumpFavorites(tester);
    await tester.tap(find.byIcon(Icons.list));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('number 2'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
      tester.widget<AnimeDetailsView>(find.byType(AnimeDetailsView)).id,
      2,
    );
  });

  testWidgets('APP-19 the list has the watch-state menu too', (tester) async {
    await pumpFavorites(tester);
    await tester.tap(find.byIcon(Icons.list));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.more_vert), findsNWidgets(3));
  });

  for (final view in ['Grid view', 'List view']) {
    testWidgets('APP-20 $view fits 320 dp with the largest text', (
      tester,
    ) async {
      await pumpFavorites(tester, size: const Size(320, 1600), textScale: 2);
      await tester.tap(find.byTooltip(view));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('APP-20 a tablet gets more than 2 columns', (tester) async {
    await pumpFavorites(tester, size: const Size(1000, 800), count: 6);
    final top = tester.getTopLeft(find.byType(AnimeGridItem).first).dy;
    final inFirstRow = find
        .byType(AnimeGridItem)
        .evaluate()
        .where((e) => tester.getTopLeft(find.byWidget(e.widget)).dy == top);
    expect(inFirstRow.length, greaterThan(2));
  });

  testWidgets('APP-13 Undo can be read, and goes away by itself', (
    tester,
  ) async {
    await pumpFavorites(tester);
    await tester.tap(find.byType(FavoriteButton).first);
    await tester.pumpAndSettle();

    final label = tester.widget<RichText>(
      find.descendant(
        of: find.byType(SnackBarAction),
        matching: find.byType(RichText),
      ),
    );
    expect(label.text.style?.color, primaryDark);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('APP-13 Undo puts the anime back with its old watch state', (
    tester,
  ) async {
    await pumpFavorites(tester);
    await tester.tap(find.byType(FavoriteButton).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(repo.requests, hasLength(2));
    expect(repo.requests.first.isFav, isTrue);
    expect(repo.requests.last.isFav, isFalse);
    expect(repo.requests.last.mal_id, repo.requests.first.mal_id);
    expect(repo.requests.last.restoreWatchState, 'unfinished');
  });

  testWidgets('APP-13 offline, Undo shows at once', (tester) async {
    await pumpFavorites(tester);
    repo.pending = Completer<void>();
    await tester.tap(find.byType(FavoriteButton).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Undo'), findsOneWidget);
    repo.pending!.complete();
    await tester.pumpAndSettle();
  });

  test('APP-13 after Undo, the old removal reports nothing', () async {
    final repo = FakeFavoritesRepo();
    final cubit = FavoriteCubit(animeRepo: repo);
    addTearDown(cubit.close);
    const removal = FavoriteAnimeRequest(
      mal_id: 1,
      title: 'One',
      image_url: '',
      score: 0,
      season: '---',
      year: 0,
      isFav: true,
    );
    final offline = repo.pending = Completer<void>();
    final removing = cubit.toggleFavorites(removal);
    repo.pending = null;
    await cubit.toggleFavorites(removal);
    offline.completeError(FavoriteException('It will be removed'));
    await removing;
    expect(cubit.state.addFavorite, isA<AsyncIdle<void>>());
    expect(cubit.state.savingIds, isEmpty);
  });

  for (final (name, size, scale) in [
    ('landscape', const Size(800, 390), 2.0),
    ('a small phone', const Size(320, 568), 3.1),
  ]) {
    testWidgets('APP-20 the list keeps room on $name with large text', (
      tester,
    ) async {
      await pumpFavorites(tester, size: size, textScale: scale);
      expect(tester.takeException(), isNull);
      final list = find.byWidgetPredicate(
        (w) => w is SingleChildScrollView && w.scrollDirection == Axis.vertical,
      );
      expect(tester.getSize(list).height, greaterThan(120));
    });
  }
}
