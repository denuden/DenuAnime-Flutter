import 'dart:async';

import 'package:denuanime/features/anime/data/request/favorite_anime_request.dart';
import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/anime/domain/repositories/anime_repo.dart';

/// Only favorites work. Set [error] to make the next changes fail.
class FakeFavoritesRepo implements AnimeRepo {
  final favorites = StreamController<List<AnimeDetailsModel>>();
  final requests = <FavoriteAnimeRequest>[];
  Object? error;

  @override
  Stream<List<AnimeDetailsModel>> getAnimeFavorites() => favorites.stream;

  @override
  Future<void> toggleFavorites(FavoriteAnimeRequest request) async {
    requests.add(request);
    if (error case final error?) throw error;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
