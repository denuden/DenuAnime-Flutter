import 'package:denuanime/features/anime/data/request/favorite_anime_request.dart';
import 'package:denuanime/features/anime/data/request/get_anime_details_full_request.dart';
import 'package:denuanime/features/anime/data/request/get_recommendations_request.dart';
import 'package:denuanime/features/anime/data/request/search_anime_request.dart';
import 'package:denuanime/features/anime/data/request/toggle_watch_state_request.dart';
import 'package:denuanime/features/anime/domain/entities/anime_characters_model.dart';
import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/anime/domain/entities/genre_model.dart';
import 'package:denuanime/features/anime/domain/entities/recommendation_model.dart';
import 'package:denuanime/features/common/entities/paginated_result_model.dart';

abstract class AnimeRepo {
  Future<PaginatedResultModel<AnimeDetailsModel>> searchAnime(
    SearchAnimeRequest request, {
    bool refresh = false,
  });
  Future<List<GenreModel>> getAllGenres({bool refresh = false});
  Future<List<RecommendationModel>> getRecommendations(
    GetRecommendationsRequest request, {
    bool refresh = false,
  });
  Future<AnimeDetailsModel> getAnimeDetailsFull(
    GetAnimeDetailsFullRequest request, {
    bool refresh = false,
  });
  Future<List<AnimeCharactersModel>> getAnimeCharacters(
    GetAnimeDetailsFullRequest request, {
    bool refresh = false,
  });

  Future<List<AnimeDetailsModel>> getLatestSchedules({bool refresh = false});

  //* ============ seasons
  Future<List<AnimeDetailsModel>> getSeasonalAnimeCurrent({
    bool refresh = false,
  });
  Future<List<AnimeDetailsModel>> getSeasonalAnimeUpcoming({
    bool refresh = false,
  });

  //* ============= FIREBASE
  //* =============
  Future<void> toggleFavorites(FavoriteAnimeRequest request);
  Stream<List<AnimeDetailsModel>> getAnimeFavorites();
  Future<void> toggleWatchState(ToggleWatchStateRequest request);
}
