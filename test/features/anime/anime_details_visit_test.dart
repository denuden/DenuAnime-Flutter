import 'dart:async';

import 'package:denuanime/features/anime/domain/entities/exception/unavailable_anime_exception.dart';
import 'package:denuanime/features/anime/data/request/get_anime_details_full_request.dart';
import 'package:denuanime/features/anime/domain/cubits/anime_cubit.dart';
import 'package:denuanime/features/anime/domain/cubits/favorite_cubit.dart';
import 'package:denuanime/features/anime/domain/cubits/recents_cubit.dart';
import 'package:denuanime/features/anime/domain/entities/anime_characters_model.dart';
import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/anime/presentation/anime_details_view.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_recents_repo.dart';

class _FakeDetailsRepo extends FakeRecentsRepo {
  Completer<AnimeDetailsModel> details = Completer();

  @override
  Future<AnimeDetailsModel> getAnimeDetailsFull(
    GetAnimeDetailsFullRequest request, {
    bool refresh = false,
  }) => details.future;

  @override
  Future<List<AnimeCharactersModel>> getAnimeCharacters(
    GetAnimeDetailsFullRequest request, {
    bool refresh = false,
  }) async => [];
}

void main() {
  testWidgets('REC-1 the visit is saved once, after the details have loaded', (
    tester,
  ) async {
    final repo = _FakeDetailsRepo();
    addTearDown(repo.close);
    final cubit = AnimeCubit(animeRepo: repo);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => FavoriteCubit(animeRepo: repo)),
          BlocProvider(create: (_) => RecentsCubit(animeRepo: repo)),
          BlocProvider(create: (_) => cubit),
        ],
        child: MaterialApp(
          theme: darkMode,
          home: const AnimeDetailsView(id: 7),
        ),
      ),
    );
    await tester.pump();
    expect(repo.saved, isEmpty);

    repo.details.complete(const AnimeDetailsModel(mal_id: 7, title: 'Seven'));
    await tester.pump();
    await tester.pump();
    expect(repo.saved.single.mal_id, 7);
    expect(repo.saved.single.title, 'Seven');

    // what pull-to-refresh does
    repo.details = Completer()
      ..complete(const AnimeDetailsModel(mal_id: 7, title: 'Seven', score: 9));
    await cubit.getAnimeDetailsFull(
      const GetAnimeDetailsFullRequest(id: 7),
      refresh: true,
    );
    await tester.pump();
    expect(repo.saved.length, 1);
  });

  testWidgets('PLAY-3 an adult title shows only that it is not available', (
    tester,
  ) async {
    final repo = _FakeDetailsRepo();
    addTearDown(repo.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => FavoriteCubit(animeRepo: repo)),
          BlocProvider(create: (_) => RecentsCubit(animeRepo: repo)),
          BlocProvider(create: (_) => AnimeCubit(animeRepo: repo)),
        ],
        child: MaterialApp(
          theme: darkMode,
          home: const AnimeDetailsView(id: 7),
        ),
      ),
    );
    await tester.pump();
    repo.details.completeError(const UnavailableAnimeException());
    await tester.pump();
    await tester.pump();

    expect(find.text("This title isn't available"), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    expect(find.text("Couldn't load this"), findsNothing);
    expect(find.byType(Image), findsNothing);
    expect(repo.saved, isEmpty);
  });
}
