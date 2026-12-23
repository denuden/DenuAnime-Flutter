import 'dart:async';

import 'package:denuanime/features/anime/domain/cubits/recents_state.dart';
import 'package:denuanime/features/anime/domain/entities/recent_anime_model.dart';
import 'package:denuanime/features/anime/domain/repositories/anime_repo.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:denuanime/utils/core/error_message.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RecentsCubit extends Cubit<RecentsState> {
  static const pageSize = 15;

  final AnimeRepo animeRepo;
  StreamSubscription<RecentsPage>? _recentsSub;

  // everything loaded so far, live and older pages together
  Map<int, RecentAnimeModel> _loaded = {};
  bool _hasOlderPages = false;

  // the server has answered since the listener started
  bool _isSynced = false;

  // drops an older page that arrives after sign-out or a list reset
  int _loadId = 0;

  RecentsCubit({required this.animeRepo}) : super(const RecentsState());

  /// Never throws: history is secondary to the details screen. Offline,
  /// Firestore queues the write and sends it later.
  Future<void> saveVisit(RecentAnimeModel anime) async {
    try {
      await animeRepo.saveRecent(anime);
    } catch (e) {
      debugPrint('recents save error: $e');
    }
  }

  /// Listens to the newest page. Does nothing when already listening.
  void start() {
    if (_recentsSub != null) return;
    _reset();
    _isSynced = false;
    emit(const RecentsState(recents: AsyncLoading()));

    try {
      _recentsSub = animeRepo
          .watchRecents(limit: pageSize)
          .listen(_onLivePage, onError: _onLiveError);
    } catch (e) {
      _onLiveError(e);
    }
  }

  void _onLivePage(RecentsPage page) {
    final live = page.animes;

    // The cache may hold old visits with newer ones missing in between, so the
    // first server answer replaces it instead of merging with it.
    final isFirstSync = !_isSynced && !page.isFromCache;
    if (isFirstSync) _isSynced = true;

    // an empty cache doesn't mean an empty history: keep loading
    if (!_isSynced && live.isEmpty) {
      emit(state.copyWith(isSyncing: true));
      return;
    }

    final isFull = live.length >= pageSize;

    // New visits come in above what's loaded, so the last live anime is
    // normally one we have. If it isn't, more than a page changed at once
    // (e.g. visits on another device while offline) and anime in between may
    // be missing: start over from the live page. A pending visit's date is a
    // guess that changes each time, so only its id counts.
    final last = isFull ? live.last : null;
    final loadedLast = _loaded[last?.mal_id];
    final hasGap =
        last != null &&
        _loaded.isNotEmpty &&
        (loadedLast == null ||
            !last.isPending && loadedLast.date_visited != last.date_visited);
    if (isFirstSync || hasGap) _reset();

    // live always wins, also when the server's date is earlier than the
    // phone's estimate it replaces
    for (final anime in live) {
      _loaded[anime.mal_id] = anime;
    }
    emit(
      state.copyWith(
        recents: AsyncData(_sorted()),
        hasNextPage: _hasOlderPages ? null : _isSynced && isFull,
        isLoadingMore: hasGap ? false : null,
        didLoadMoreFail: hasGap ? false : null,
        isSyncing: !_isSynced,
      ),
    );
  }

  void _onLiveError(Object e) {
    debugPrint('recents error: $e');
    _recentsSub?.cancel();
    _recentsSub = null;
    _reset();
    emit(RecentsState(recents: AsyncFailure(errorMessage(e))));
  }

  Future<void> loadMore() async {
    final current = state.recents;
    if (current is! AsyncData<List<RecentAnimeModel>>) return;
    if (state.isLoadingMore || !state.hasNextPage) return;
    final before = current.value.last.date_visited;
    if (before == null) return;

    final id = _loadId;
    emit(state.copyWith(isLoadingMore: true, didLoadMoreFail: false));

    try {
      final page = await animeRepo.getRecentsBefore(before, limit: pageSize);
      if (isClosed || id != _loadId) return;
      _hasOlderPages = true;
      for (final anime in page) {
        // revisited while this page loaded: keep the newer, live one
        _loaded.putIfAbsent(anime.mal_id, () => anime);
      }
      emit(
        state.copyWith(
          recents: AsyncData(_sorted()),
          isLoadingMore: false,
          hasNextPage: page.length >= pageSize,
        ),
      );
    } catch (e) {
      debugPrint('recents page error: $e');
      if (isClosed || id != _loadId) return;
      emit(state.copyWith(isLoadingMore: false, didLoadMoreFail: true));
    }
  }

  void stop() {
    _recentsSub?.cancel();
    _recentsSub = null;
    _reset();
    emit(const RecentsState());
  }

  //? ============ helpers
  void _reset() {
    _loadId++;
    _loaded = {};
    _hasOlderPages = false;
  }

  List<RecentAnimeModel> _sorted() {
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    return _loaded.values.toList()..sort(
      (a, b) => (b.date_visited ?? epoch).compareTo(a.date_visited ?? epoch),
    );
  }

  @override
  Future<void> close() {
    _recentsSub?.cancel();
    return super.close();
  }
}
