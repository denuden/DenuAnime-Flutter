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

  // * ================== search anime
  Future<void> searchAnime(
    SearchAnimeRequest request, {
    bool refresh = false,
  }) async {
    final id = ++_searchId;
    _currentRequest = request.copyWith(page: () => 1);
    emit(
      state.copyWith(
        animes: const AsyncLoading(),
        hasNextPage: false,
        isLoadingMore: false,
      ),
    );
    try {
      final result = await animeRepo.searchAnime(
        _currentRequest,
        refresh: refresh,
      );

      if (isClosed || id != _searchId) return;
      emit(
        state.copyWith(
          animes: AsyncData(result.items),
          hasNextPage: result.hasNextPage,
        ),
      );
    } on HttpException catch (e) {
      if (isClosed || id != _searchId) return;
      emit(state.copyWith(animes: AsyncFailure(e.message.toString())));
    } catch (e) {
      if (isClosed || id != _searchId) return;
      emit(state.copyWith(animes: AsyncFailure(errorMessage(e))));
    }
  }

  Future<void> loadMoreAnime() async {
    final current = state.animes;
    if (current is! AsyncData<List<AnimeDetailsModel>>) return;
    if (state.isLoadingMore || !state.hasNextPage) return;

    emit(state.copyWith(isLoadingMore: true));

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
      emit(state.copyWith(isLoadingMore: false));
    }
  }

  // * ================== end search anime

  // kept here so that loading the genres again doesn't clear the choice
  final Set<int> _selectedGenres = {};

  Future<void> getAllGenres({bool refresh = false}) async {
    emit(state.copyWith(genres: const AsyncLoading()));

    try {
      final genres = await animeRepo.getAllGenres(refresh: refresh);
      if (isClosed) return;
      emit(state.copyWith(genres: AsyncData(_withSelection(genres))));
    } on HttpException catch (e) {
      if (isClosed) return;
      emit(state.copyWith(genres: AsyncFailure(e.message)));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(genres: AsyncFailure(errorMessage(e))));
    }
  }

  Future<void> getAllRecommendations(
    GetRecommendationsRequest request, {
    bool refresh = false,
  }) async {
    emit(state.copyWith(recommendations: const AsyncLoading()));

    try {
      final result = await animeRepo.getRecommendations(
        request,
        refresh: refresh,
      );
      if (isClosed) return;
      emit(state.copyWith(recommendations: AsyncData(result)));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(recommendations: AsyncFailure(errorMessage(e))));
    }
  }

  Future<void> getAnimeDetailsFull(
    GetAnimeDetailsFullRequest request, {
    bool refresh = false,
  }) async {
    emit(state.copyWith(animeDetails: const AsyncLoading()));

    try {
      final result = await animeRepo.getAnimeDetailsFull(
        request,
        refresh: refresh,
      );
      if (isClosed) return;
      emit(state.copyWith(animeDetails: AsyncData(result)));
    } on HttpException catch (e) {
      if (isClosed) return;
      emit(state.copyWith(animeDetails: AsyncFailure(e.message.toString())));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(animeDetails: AsyncFailure(errorMessage(e))));
    }
  }

  Future<void> getAnimeCharacters(
    GetAnimeDetailsFullRequest request, {
    bool refresh = false,
  }) async {
    emit(state.copyWith(characters: const AsyncLoading()));

    try {
      final result = await animeRepo.getAnimeCharacters(
        request,
        refresh: refresh,
      );
      if (isClosed) return;
      emit(state.copyWith(characters: AsyncData(result)));
    } on HttpException catch (e) {
      if (isClosed) return;
      emit(state.copyWith(characters: AsyncFailure(e.message.toString())));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(characters: AsyncFailure(errorMessage(e))));
    }
  }

  Future<void> getLatestSchedules({bool refresh = false}) =>
      _loadRecents(() => animeRepo.getLatestSchedules(refresh: refresh));

  Future<void> getSeasonalAnimeCurrent({bool refresh = false}) =>
      _loadRecents(() => animeRepo.getSeasonalAnimeCurrent(refresh: refresh));

  Future<void> getSeasonalAnimeUpcoming({bool refresh = false}) =>
      _loadRecents(() => animeRepo.getSeasonalAnimeUpcoming(refresh: refresh));

  // latest recents load wins: a tab switch or pull-to-refresh while one is
  // still queued must go through, and the older answer is dropped
  int _recentsId = 0;

  Future<void> _loadRecents(
    Future<List<AnimeDetailsModel>> Function() fetch,
  ) async {
    final id = ++_recentsId;
    emit(state.copyWith(recents: const AsyncLoading()));

    try {
      final result = await fetch();
      if (isClosed || id != _recentsId) return;
      emit(state.copyWith(recents: AsyncData(result)));
    } on HttpException catch (e) {
      if (isClosed || id != _recentsId) return;
      emit(state.copyWith(recents: AsyncFailure(e.message.toString())));
    } catch (e) {
      if (isClosed || id != _recentsId) return;
      emit(state.copyWith(recents: AsyncFailure(errorMessage(e))));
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
