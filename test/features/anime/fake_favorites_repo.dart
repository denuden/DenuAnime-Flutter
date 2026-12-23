import 'dart:async';

import 'package:denuanime/features/anime/data/request/favorite_anime_request.dart';
import 'package:denuanime/features/anime/data/request/toggle_watch_state_request.dart';
import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/anime/domain/repositories/anime_repo.dart';

/// Only favorites work. Set [error] to make the next changes fail.
class FakeFavoritesRepo implements AnimeRepo {
  final favorites = StreamController<List<AnimeDetailsModel>>();
  final requests = <FavoriteAnimeRequest>[];
  Object? error;

  /// Set it to keep the next change waiting, as when offline.
  Completer<void>? pending;

  @override
  Stream<List<AnimeDetailsModel>> getAnimeFavorites() => favorites.stream;

  @override
  Future<void> toggleFavorites(FavoriteAnimeRequest request) async {
    requests.add(request);
    await pending?.future;
    if (error case final error?) throw error;
  }

  @override
  Future<void> toggleWatchState(ToggleWatchStateRequest request) async {
    if (error case final error?) throw error;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
