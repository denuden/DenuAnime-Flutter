import 'package:denuanime/utils/core/network/api_cache.dart';
import 'package:denuanime/features/anime/data/request/get_anime_details_full_request.dart';
import 'package:denuanime/features/anime/data/request/get_recommendations_request.dart';
import 'package:denuanime/features/anime/data/request/search_anime_request.dart';
import 'package:denuanime/features/anime/data/response/get_all_genre_response.dart';
import 'package:denuanime/features/anime/data/response/get_anime_characters_response.dart';
import 'package:denuanime/features/anime/data/response/get_anime_details_full_response.dart';
import 'package:denuanime/features/anime/data/response/get_latest_schedules_response.dart';
import 'package:denuanime/features/anime/data/response/get_producers_response.dart';
import 'package:denuanime/features/anime/data/response/get_recommendations_response.dart';
import 'package:denuanime/features/anime/data/response/get_seasonal_anime_response.dart';
import 'package:denuanime/features/anime/data/response/search_anime_response.dart';
import 'package:dio/dio.dart';

class AnimeApiDatasource {
  final Dio dio;

  AnimeApiDatasource(this.dio);

  // PLAY-1: no list may return adult anime (rated R+ or Rx), so every list
  // request asks the API's safe filter, whatever the screen's own filters say.
  static const _safeOnly = {'sfw': 'true'};

  Future<GetAllGenreResponse> getAllGenre({bool refresh = false}) async {
    final response = await dio.get<Map<String, dynamic>>(
      "/genres/anime",
      options: ApiCache.options(refresh: refresh, keepFor: ApiCache.genresTtl),
    );

    return GetAllGenreResponse.fromJson(response.data as Map<String, dynamic>);
  }

  /// Most popular first. An empty [query] lists them all.
  Future<GetProducersResponse> getProducers({
    required String query,
    required int limit,
  }) async {
    final response = await dio.get<Map<String, dynamic>>(
      "/producers",
      queryParameters: {
        if (query.isNotEmpty) 'q': query,
        'order_by': 'favorites',
        'sort': 'desc',
        'limit': limit,
      },
    );

    return GetProducersResponse.fromJson(response.data as Map<String, dynamic>);
  }

  Future<SearchAnimeResponse> searchAnime(
    SearchAnimeRequest request, {
    bool refresh = false,
  }) async {
    final response = await dio.get<Map<String, dynamic>>(
      "/anime",
      queryParameters: {...request.toQueryParameters(), ..._safeOnly},
      options: ApiCache.options(refresh: refresh),
    );

    return SearchAnimeResponse.fromJson(response.data as Map<String, dynamic>);
  }

  Future<GetRecommendationsResponse> getRecommendations(
    GetRecommendationsRequest request, {
    bool refresh = false,
  }) async {
    final response = await dio.get<Map<String, dynamic>>(
      "/recommendations/anime",
      queryParameters: {...request.toQueryParameters(), ..._safeOnly},
      options: ApiCache.options(refresh: refresh),
    );

    return GetRecommendationsResponse.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<GetAnimeDetailsFullResponse> getAnimeDetailsFull(
    GetAnimeDetailsFullRequest request, {
    bool refresh = false,
  }) async {
    final response = await dio.get<Map<String, dynamic>>(
      "/anime/${request.id}/full",
      options: ApiCache.options(refresh: refresh),
    );

    return GetAnimeDetailsFullResponse.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<GetAnimeCharactersResponse> getAnimeCharacters(
    GetAnimeDetailsFullRequest request, {
    bool refresh = false,
  }) async {
    final response = await dio.get<Map<String, dynamic>>(
      "/anime/${request.id}/characters",
      options: ApiCache.options(refresh: refresh),
    );

    return GetAnimeCharactersResponse.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<GetLatestSchedulesResponse> getLatestSchedules({
    bool refresh = false,
  }) async {
    final response = await dio.get<Map<String, dynamic>>(
      "/schedules",
      queryParameters: _safeOnly,
      options: ApiCache.options(refresh: refresh),
    );

    return GetLatestSchedulesResponse.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  //* ========= SEASONS
  Future<GetSeasonalAnimeResponse> getSeasonalAnimeCurrent({
    bool refresh = false,
  }) async {
    final response = await dio.get<Map<String, dynamic>>(
      "/seasons/now",
      queryParameters: _safeOnly,
      options: ApiCache.options(refresh: refresh),
    );

    return GetSeasonalAnimeResponse.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<GetSeasonalAnimeResponse> getSeasonalAnimeUpcoming({
    bool refresh = false,
  }) async {
    final response = await dio.get<Map<String, dynamic>>(
      "/seasons/upcoming",
      queryParameters: _safeOnly,
      options: ApiCache.options(refresh: refresh),
    );

    return GetSeasonalAnimeResponse.fromJson(
      response.data as Map<String, dynamic>,
    );
  }
}
