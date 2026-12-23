import 'package:denuanime/features/anime/domain/entities/recent_anime_model.dart';
import 'package:denuanime/utils/core/async_value.dart';

class RecentsState {
  final Async<List<RecentAnimeModel>> recents;
  final bool isLoadingMore;
  final bool hasNextPage;
  final bool didLoadMoreFail;

  /// Only the phone's cache has answered so far, not the server.
  final bool isSyncing;

  const RecentsState({
    this.recents = const AsyncIdle(),
    this.isLoadingMore = false,
    this.hasNextPage = false,
    this.didLoadMoreFail = false,
    this.isSyncing = false,
  });

  RecentsState copyWith({
    Async<List<RecentAnimeModel>>? recents,
    bool? isLoadingMore,
    bool? hasNextPage,
    bool? didLoadMoreFail,
    bool? isSyncing,
  }) {
    return RecentsState(
      recents: recents ?? this.recents,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      didLoadMoreFail: didLoadMoreFail ?? this.didLoadMoreFail,
      isSyncing: isSyncing ?? this.isSyncing,
    );
  }
}
