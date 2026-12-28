import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:denuanime/features/anime/data/datasource/anime_api_datasource.dart';
import 'package:denuanime/features/anime/data/datasource/anime_firebase_datasource.dart';
import 'package:denuanime/features/anime/data/repositories/anime_repo_impl.dart';
import 'package:denuanime/features/anime/data/request/get_anime_details_full_request.dart';
import 'package:denuanime/features/anime/data/request/get_recommendations_request.dart';
import 'package:denuanime/features/anime/data/request/search_anime_request.dart';
import 'package:denuanime/features/anime/domain/entities/exception/unavailable_anime_exception.dart';
import 'package:denuanime/features/main/presentation/common/dropdown_menu_filter.dart';
import 'package:denuanime/utils/core/api_client.dart';
import 'package:denuanime/utils/core/error_message.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../utils/network/fake_adapter.dart';

class _NoFirebase extends Fake implements AnimeFirebaseDatasource {
  @override
  FirebaseFirestore get firebaseFirestore => throw UnimplementedError();
  @override
  FirebaseAuth get firebaseAuth => throw UnimplementedError();
}

void main() {
  (AnimeRepoImpl, FakeAdapter) build(Object data) {
    final adapter = FakeAdapter((_, _) async => jsonBody({'data': data}));
    final dio = ApiClient.create(adapter: adapter, sleep: FakeClock().sleep);
    return (AnimeRepoImpl(AnimeApiDatasource(dio), _NoFirebase()), adapter);
  }

  test('PLAY-1 every anime list asks the API for safe titles only', () async {
    final (repo, adapter) = build([
      {'title': 'Any'},
    ]);
    await repo.searchAnime(const SearchAnimeRequest(q: 'a', rating: 'rx'));
    await repo.getRecommendations(const GetRecommendationsRequest(limit: '2'));
    await repo.getLatestSchedules();
    await repo.getSeasonalAnimeCurrent();
    await repo.getSeasonalAnimeUpcoming();

    expect(adapter.calls, hasLength(5));
    for (final call in adapter.calls) {
      expect(call.uri.queryParameters['sfw'], 'true', reason: call.path);
    }
    expect(adapter.calls.first.uri.queryParameters['q'], 'a');
  });

  test('PLAY-2 the filters offer no adult rating or genre', () async {
    expect(DropdownMenuFilter.ratingApiValues, isNot(contains('rx')));
    expect(DropdownMenuFilter.ratingApiValues, isNot(contains('r')));
    expect(
      DropdownMenuFilter.ratingApiValues,
      hasLength(DropdownMenuFilter.ratingLabels.length),
    );

    final (repo, _) = build([
      {'mal_id': 1, 'name': 'Action'},
      {'mal_id': 12, 'name': 'Hentai'},
      {'mal_id': 49, 'name': 'Erotica'},
    ]);
    final genres = await repo.getAllGenres();
    expect(genres.map((genre) => genre.name), ['Action']);
  });

  test('PLAY-3 an adult title says it is not available', () async {
    const adult = [
      {'mal_id': 5, 'rating': 'Rx - Hentai'},
      {'mal_id': 5, 'rating': 'R+ - Mild Nudity'},
      {
        'mal_id': 5,
        'genres': [
          {'mal_id': 12, 'name': 'Hentai'},
        ],
      },
      {
        'mal_id': 5,
        'explicit_genres': [
          {'mal_id': 49, 'name': 'Erotica'},
        ],
      },
    ];
    for (final anime in adult) {
      final (repo, _) = build(anime);
      await expectLater(
        repo.getAnimeDetailsFull(const GetAnimeDetailsFullRequest(id: 5)),
        throwsA(isA<UnavailableAnimeException>()),
      );
    }
    expect(
      errorMessage(const UnavailableAnimeException(), showDetails: false),
      "This title isn't available",
    );
  });

  test('PLAY-3 other titles still open', () async {
    final (repo, _) = build({
      'mal_id': 7,
      'rating': 'R - 17+ (violence & profanity)',
    });
    final anime = await repo.getAnimeDetailsFull(
      const GetAnimeDetailsFullRequest(id: 7),
    );
    expect(anime.mal_id, 7);
  });
}
