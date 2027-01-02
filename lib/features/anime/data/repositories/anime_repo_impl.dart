import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:denuanime/features/anime/data/datasource/anime_api_datasource.dart';
import 'package:denuanime/features/anime/data/datasource/anime_firebase_datasource.dart';
import 'package:denuanime/features/anime/data/request/favorite_anime_request.dart';
import 'package:denuanime/features/anime/data/request/get_anime_details_full_request.dart';
import 'package:denuanime/features/anime/data/request/get_recommendations_request.dart';
import 'package:denuanime/features/anime/data/request/search_anime_request.dart';
import 'package:denuanime/features/anime/data/request/toggle_watch_state_request.dart';
import 'package:denuanime/features/anime/domain/entities/adult_content.dart';
import 'package:denuanime/features/anime/domain/entities/anime_characters_model.dart';
import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/anime/domain/entities/exception/list_exception.dart';
import 'package:denuanime/features/anime/domain/entities/exception/unavailable_anime_exception.dart';
import 'package:denuanime/features/anime/domain/entities/genre_model.dart';
import 'package:denuanime/features/anime/domain/entities/producer_model.dart';
import 'package:denuanime/features/anime/domain/entities/recent_anime_model.dart';
import 'package:denuanime/features/anime/domain/entities/recommendation_model.dart';
import 'package:denuanime/features/anime/domain/repositories/anime_repo.dart';
import 'package:denuanime/features/common/entities/paginated_result_model.dart';

class AnimeRepoImpl implements AnimeRepo {
  final AnimeApiDatasource api;
  final AnimeFirebaseDatasource firebase;

  AnimeRepoImpl(this.api, this.firebase);

  @override
  Future<List<GenreModel>> getAllGenres({bool refresh = false}) async {
    final response = await api.getAllGenre(refresh: refresh);

    if (response.data?.isNotEmpty == true && response.data != null) {
      return [
        for (final genre in response.data ?? <GenreModel>[])
          if (!genre.isAdult) genre,
      ];
    } else if (!refresh) {
      // genres are cached for a day, so make sure this isn't a bad old answer
      return getAllGenres(refresh: true);
    } else {
      throw const HttpException("No genres found.");
    }
  }

  @override
  Future<List<ProducerModel>> getProducers({String query = ''}) async {
    // asks for more than it returns: the adult ones are left out, and a short
    // name like "ING" is part of many more popular ones (100 is the API's most)
    final response = await api.getProducers(
      query: query,
      limit: query.isEmpty ? 60 : 100,
    );
    final producers = (response.data ?? []).where((e) => !e.isAdult).toList();

    final name = query.toLowerCase();
    bool isExact(ProducerModel e) =>
        e.titles?.any((title) => title.title?.toLowerCase() == name) ?? false;

    return [
      ...producers.where(isExact),
      ...producers.where((e) => !isExact(e)),
    ].take(50).toList();
  }

  @override
  Future<PaginatedResultModel<AnimeDetailsModel>> searchAnime(
    SearchAnimeRequest request, {
    bool refresh = false,
  }) async {
    final response = await api.searchAnime(request, refresh: refresh);

    // an empty list is a valid result (e.g. filters with no matches), not an error
    return PaginatedResultModel(
      items: response.data ?? [],
      currentPage: response.pagination?.current_page ?? (request.page ?? 1),
      hasNextPage: response.pagination?.has_next_page ?? false,
    );
  }

  @override
  Future<List<RecommendationModel>> getRecommendations(
    GetRecommendationsRequest request, {
    bool refresh = false,
  }) async {
    final response = await api.getRecommendations(request, refresh: refresh);

    if (response.data?.isNotEmpty == true && response.data != null) {
      return response.data ?? [];
    } else {
      throw const HttpException("No recommendations found.");
    }
  }

  @override
  Future<AnimeDetailsModel> getAnimeDetailsFull(
    GetAnimeDetailsFullRequest request, {
    bool refresh = false,
  }) async {
    final response = await api.getAnimeDetailsFull(request, refresh: refresh);

    if (response.data != null) {
      final anime = response.data ?? const AnimeDetailsModel();
      // the lists are filtered, but a related title, a recommendation or an
      // old favorite can still lead here
      if (anime.isAdult) throw const UnavailableAnimeException();
      return anime;
    } else {
      throw HttpException("Cannot find anime with id of ${request.id}");
    }
  }

  @override
  Future<List<AnimeCharactersModel>> getAnimeCharacters(
    GetAnimeDetailsFullRequest request, {
    bool refresh = false,
  }) async {
    final response = await api.getAnimeCharacters(request, refresh: refresh);

    if (response.data != null) {
      return response.data ?? [];
    } else {
      throw HttpException("Cannot find anime with id of ${request.id}");
    }
  }

  @override
  Future<List<AnimeDetailsModel>> getLatestSchedules({
    bool refresh = false,
  }) async {
    final response = await api.getLatestSchedules(refresh: refresh);

    if (response.data?.isNotEmpty == true && response.data != null) {
      return response.data ?? [];
    } else {
      throw const HttpException("Cannot find latest schedules of anime");
    }
  }

  @override
  Future<List<AnimeDetailsModel>> getSeasonalAnimeCurrent({
    bool refresh = false,
  }) async {
    final response = await api.getSeasonalAnimeCurrent(refresh: refresh);

    if (response.data?.isNotEmpty == true && response.data != null) {
      return response.data ?? [];
    } else {
      throw const HttpException("Cannot find latest schedules of anime");
    }
  }

  @override
  Future<List<AnimeDetailsModel>> getSeasonalAnimeUpcoming({
    bool refresh = false,
  }) async {
    final response = await api.getSeasonalAnimeUpcoming(refresh: refresh);

    if (response.data?.isNotEmpty == true && response.data != null) {
      return response.data ?? [];
    } else {
      throw const HttpException("Cannot find latest schedules of anime");
    }
  }

  //*======== firebase
  @override
  Future<void> toggleFavorites(FavoriteAnimeRequest request) async {
    return await firebase.toggleFavorite(request);
  }

  @override
  Stream<List<AnimeDetailsModel>> getAnimeFavorites() {
    return firebase
        .getAnimeList()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => AnimeDetailsModel.fromFirebaseJson(doc.data()))
              .toList(),
        )
        .handleError((Object error) {
          throw ListException(
            error is FirebaseException ? error.message : error.toString(),
          );
        });
  }

  @override
  Future<void> toggleWatchState(ToggleWatchStateRequest request) async {
    return await firebase.toggleWatchState(request);
  }

  @override
  Future<void> saveRecent(RecentAnimeModel anime) => firebase.saveRecent(anime);

  @override
  Stream<RecentsPage> watchRecents({required int limit}) => firebase
      .watchRecents(limit: limit)
      .map(
        (snapshot) => (
          animes: _toRecents(snapshot),
          isFromCache: snapshot.metadata.isFromCache,
        ),
      );

  @override
  Future<List<RecentAnimeModel>> getRecentsBefore(
    DateTime before, {
    required int limit,
  }) async => _toRecents(await firebase.getRecentsBefore(before, limit: limit));

  List<RecentAnimeModel> _toRecents(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) =>
      RecentAnimeModel.listFromFirebase(snapshot.docs.map((doc) => doc.data()));
}
