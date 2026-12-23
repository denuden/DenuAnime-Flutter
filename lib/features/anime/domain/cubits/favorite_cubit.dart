import 'dart:async';

import 'package:denuanime/features/anime/data/request/favorite_anime_request.dart';
import 'package:denuanime/features/anime/data/request/toggle_watch_state_request.dart';
import 'package:denuanime/features/anime/domain/cubits/favorite_state.dart';
import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/anime/domain/repositories/anime_repo.dart';
import 'package:denuanime/features/anime/domain/entities/exception/add_favorite_exception.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:denuanime/utils/core/error_message.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FavoriteCubit extends Cubit<FavoriteState> {
  final AnimeRepo animeRepo;
  StreamSubscription<List<AnimeDetailsModel>>? _favoritesSub;

  FavoriteCubit({required this.animeRepo}) : super(const FavoriteState());

  /// Returns true when the write went through, so callers can follow up
  /// (e.g. the Undo snackbar) only on success. Offline it's true as well: the
  /// change is already on the phone.
  Future<bool> toggleFavorites(FavoriteAnimeRequest request) async {
    emit(state.copyWith(addFavorite: const AsyncLoading()));

    //ads the saving ids to load only the one getting saved
    final id = request.mal_id;
    emit(state.copyWith(savingIds: {...state.savingIds, id}));
    try {
      await animeRepo.toggleFavorites(request);

      emit(state.copyWith(savingIds: {...state.savingIds}..remove(id)));

      if (isClosed) return true;
      emit(state.copyWith(addFavorite: const AsyncIdle()));
      return true;
    } catch (e) {
      if (isClosed) return false;
      emit(state.copyWith(addFavorite: AsyncFailure(_favoriteError(e))));
      emit(state.copyWith(savingIds: {...state.savingIds}..remove(id)));
      return e is FavoriteException && e.isQueued;
    }
  }

  Future<void> toggleWatchState(ToggleWatchStateRequest request) async {
    emit(state.copyWith(toggleWatchState: const AsyncLoading()));
    try {
      await animeRepo.toggleWatchState(request);

      if (isClosed) return;
      emit(state.copyWith(toggleWatchState: const AsyncIdle()));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(toggleWatchState: AsyncFailure(_favoriteError(e))));
    }
  }

  void start() {
    _favoritesSub?.cancel();
    emit(state.copyWith(favorites: const AsyncLoading()));

    _favoritesSub = animeRepo.getAnimeFavorites().listen(
      (list) {
        emit(
          state.copyWith(
            favorites: AsyncData(list),
            /*
           final ids = <int>{};
            for (final a in list) {
              if (a.mal_id != null) {
                ids.add(a.mal_id!);
              }
            }
          */
            ids: {
              for (final a in list)
                if (a.mal_id != null) a.mal_id!,
            },
          ),
        );
      },
      onError: (Object e) {
        debugPrint('favorites error: $e');
        emit(state.copyWith(favorites: AsyncFailure(errorMessage(e))));
      },
    );
  }

  void stop() {
    _favoritesSub?.cancel();
    _favoritesSub = null;
    emit(const FavoriteState());
  }

  // the app's own FavoriteException texts are already safe to show
  String _favoriteError(Object e) =>
      e is FavoriteException ? e.message : errorMessage(e);

  @override
  Future<void> close() {
    _favoritesSub?.cancel();
    return super.close();
  }
}
