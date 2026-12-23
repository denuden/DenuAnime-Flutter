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

  // Offline a change is only reported after 10 s. If the same anime was changed
  // again meanwhile (Undo), the older result says nothing.
  int _changeId = 0;
  final Map<int, int> _latestChange = {};

  Future<void> toggleFavorites(FavoriteAnimeRequest request) async {
    //ads the saving ids to load only the one getting saved
    final id = request.mal_id;
    final change = _latestChange[id] = ++_changeId;
    emit(
      state.copyWith(
        addFavorite: const AsyncLoading(),
        savingIds: {...state.savingIds, id},
      ),
    );

    Async<void> result = const AsyncIdle();
    try {
      await animeRepo.toggleFavorites(request);
    } catch (e) {
      result = AsyncFailure(_favoriteError(e));
    }
    if (isClosed || _latestChange[id] != change) return;
    _latestChange.remove(id);
    emit(
      state.copyWith(
        addFavorite: result,
        savingIds: {...state.savingIds}..remove(id),
      ),
    );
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
