import 'dart:io';

import 'package:denuanime/features/anime/data/request/get_anime_details_full_request.dart';
import 'package:denuanime/features/anime/data/request/get_recommendations_request.dart';
import 'package:denuanime/features/anime/data/request/search_anime_request.dart';
import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/anime/domain/entities/genre_model.dart';
import 'package:denuanime/features/anime/domain/repositories/anime_repo.dart';
import 'package:denuanime/features/anime/domain/cubits/anime_state.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:denuanime/utils/core/error_message.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AnimeCubit extends Cubit<AnimeState> {
  final AnimeRepo animeRepo;

  //holder
  SearchAnimeRequest _currentRequest = const SearchAnimeRequest();

  AnimeCubit({required this.animeRepo}) : super(const AnimeState());

  // drops responses from older searches that finish late
  int _searchId = 0;
  bool _isRefreshing = false;

  // Every load below returns the reason when it failed, or null. A failed
  // refresh keeps the old data, so the screen shows the reason in a snackbar.

  // * ================== search anime
  Future<String?> searchAnime(
    SearchAnimeRequest request, {
    bool refresh = false,
  }) async {
    final id = ++_searchId;
    final firstPage = request.copyWith(page: () => 1);
    final animes = state.animes.loading(refresh: refresh);
    _isRefreshing = animes is AsyncData;
    if (!_isRefreshing) _currentRequest = firstPage;
    emit(
      state.copyWith(
        animes: animes,
        hasNextPage: _isRefreshing && state.hasNextPage,
        isLoadingMore: false,
        didLoadMoreFail: _isRefreshing && state.didLoadMoreFail,
      ),
    );
    try {
      final result = await animeRepo.searchAnime(firstPage, refresh: refresh);

      if (isClosed || id != _searchId) return null;
      _isRefreshing = false;
      _currentRequest = firstPage;
      emit(
        state.copyWith(
          animes: AsyncData(result.items),
          hasNextPage: result.hasNextPage,
          didLoadMoreFail: false,
        ),
      );
      return null;
    } catch (e) {
      if (isClosed || id != _searchId) return null;
      _isRefreshing = false;
      final message = _reason(e);
      emit(state.copyWith(animes: state.animes.failed(message)));
      return message;
    }
  }

  Future<void> loadMoreAnime() async {
    final current = state.animes;
    if (current is! AsyncData<List<AnimeDetailsModel>>) return;
    if (_isRefreshing || state.isLoadingMore || !state.hasNextPage) return;

    emit(state.copyWith(isLoadingMore: true, didLoadMoreFail: false));

    final id = _searchId;
    final nextPage = (_currentRequest.page ?? 1) + 1;
    final nextRequest = _currentRequest.copyWith(page: () => nextPage);

    try {
      final result = await animeRepo.searchAnime(nextRequest);
      if (isClosed || id != _searchId) return;
      _currentRequest = nextRequest;
      emit(
        state.copyWith(
          animes: AsyncData([...current.value, ...result.items]),
          isLoadingMore: false,
          hasNextPage: result.hasNextPage,
        ),
      );
    } catch (e) {
      if (isClosed || id != _searchId) return;
      emit(state.copyWith(isLoadingMore: false, didLoadMoreFail: true));
    }
  }

  // HttpException texts are the app's own, written by the repos
  String _reason(Object e) => e is HttpException ? e.message : errorMessage(e);

  // * ================== end search anime

  // kept here so that loading the genres again doesn't clear the choice
  final Set<int> _selectedGenres = {};

  /// For a new Home (after signing out), which starts without filters.
  void clearGenreSelection() => _selectedGenres.clear();

  Future<String?> getAllGenres({bool refresh = false}) async {
    emit(state.copyWith(genres: state.genres.loading(refresh: refresh)));

    try {
      final genres = await animeRepo.getAllGenres(refresh: refresh);
      if (isClosed) return null;
      emit(state.copyWith(genres: AsyncData(_withSelection(genres))));
      return null;
    } catch (e) {
      if (isClosed) return null;
      final message = _reason(e);
      emit(state.copyWith(genres: state.genres.failed(message)));
      return message;
    }
  }

  Future<String?> getAllRecommendations(
    GetRecommendationsRequest request, {
    bool refresh = false,
  }) async {
    emit(
      state.copyWith(
        recommendations: state.recommendations.loading(refresh: refresh),
      ),
    );

    try {
      final result = await animeRepo.getRecommendations(
        request,
        refresh: refresh,
      );
      if (isClosed) return null;
      emit(state.copyWith(recommendations: AsyncData(result)));
      return null;
    } catch (e) {
      if (isClosed) return null;
      final message = _reason(e);
      emit(
        state.copyWith(recommendations: state.recommendations.failed(message)),
      );
      return message;
    }
  }

  Future<String?> getAnimeDetailsFull(
    GetAnimeDetailsFullRequest request, {
    bool refresh = false,
  }) async {
    emit(
      state.copyWith(
        animeDetails: state.animeDetails.loading(refresh: refresh),
      ),
    );

    try {
      final result = await animeRepo.getAnimeDetailsFull(
        request,
        refresh: refresh,
      );
      if (isClosed) return null;
      emit(state.copyWith(animeDetails: AsyncData(result)));
      return null;
    } catch (e) {
      if (isClosed) return null;
      final message = _reason(e);
      emit(state.copyWith(animeDetails: state.animeDetails.failed(message)));
      return message;
    }
  }

  Future<String?> getAnimeCharacters(
    GetAnimeDetailsFullRequest request, {
    bool refresh = false,
  }) async {
    emit(
      state.copyWith(characters: state.characters.loading(refresh: refresh)),
    );

    try {
      final result = await animeRepo.getAnimeCharacters(
        request,
        refresh: refresh,
      );
      if (isClosed) return null;
      emit(state.copyWith(characters: AsyncData(result)));
      return null;
    } catch (e) {
      if (isClosed) return null;
      final message = _reason(e);
      emit(state.copyWith(characters: state.characters.failed(message)));
      return message;
    }
  }

  Future<String?> getLatestSchedules({bool refresh = false}) => _loadRecents(
    () => animeRepo.getLatestSchedules(refresh: refresh),
    refresh: refresh,
  );

  Future<String?> getSeasonalAnimeCurrent({bool refresh = false}) =>
      _loadRecents(
        () => animeRepo.getSeasonalAnimeCurrent(refresh: refresh),
        refresh: refresh,
      );

  Future<String?> getSeasonalAnimeUpcoming({bool refresh = false}) =>
      _loadRecents(
        () => animeRepo.getSeasonalAnimeUpcoming(refresh: refresh),
        refresh: refresh,
      );

  // latest recents load wins: a tab switch or pull-to-refresh while one is
  // still queued must go through, and the older answer is dropped
  int _recentsId = 0;

  Future<String?> _loadRecents(
    Future<List<AnimeDetailsModel>> Function() fetch, {
    required bool refresh,
  }) async {
    final id = ++_recentsId;
    emit(state.copyWith(recents: state.recents.loading(refresh: refresh)));

    try {
      final result = await fetch();
      if (isClosed || id != _recentsId) return null;
      emit(state.copyWith(recents: AsyncData(result)));
      return null;
    } catch (e) {
      if (isClosed || id != _recentsId) return null;
      final message = _reason(e);
      emit(state.copyWith(recents: state.recents.failed(message)));
      return message;
    }
  }

  //? ====================== local calls
  String toggleGenre(int malId, bool selected) {
    final current = state.genres;
    if (current is! AsyncData<List<GenreModel>>) return '';

    selected ? _selectedGenres.add(malId) : _selectedGenres.remove(malId);
    final updatedGenres = _withSelection(current.value);
    emit(state.copyWith(genres: AsyncData(updatedGenres)));

    return updatedGenres
        .where((g) => g.is_selected)
        .map((g) => g.mal_id.toString())
        .join(',');
  }

  List<GenreModel> _withSelection(List<GenreModel> genres) {
    if (_selectedGenres.isEmpty && !genres.any((g) => g.is_selected)) {
      return genres;
    }
    final updatedGenres = [
      for (final genre in genres)
        genre.copyWith(is_selected: _selectedGenres.contains(genre.mal_id)),
    ];

    updatedGenres.sort((a, b) {
      // Selected first
      if (a.is_selected != b.is_selected) {
        return a.is_selected ? -1 : 1;
      }

      // Alphabetical within each group
      return (a.name ?? '').compareTo(b.name ?? '');
    });

    return updatedGenres;
  }
}
