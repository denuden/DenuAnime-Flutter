import 'dart:async';

import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/anime/domain/entities/recent_anime_model.dart';
import 'package:denuanime/features/anime/domain/repositories/anime_repo.dart';

final baseDate = DateTime(2026, 12, 22, 12);

/// Visited [minutesAgo] minutes before [baseDate].
RecentAnimeModel recent(int id, {required int minutesAgo}) => RecentAnimeModel(
  mal_id: id,
  title: 'Anime $id',
  score: 9.2,
  season: 'fall',
  year: 2023,
  date_visited: baseDate.subtract(Duration(minutes: minutesAgo)),
);

/// Ids [from]..[to], each visited id minutes ago, so a lower id is newer.
List<RecentAnimeModel> recentRange(int from, int to) => [
  for (var id = from; id <= to; id++) recent(id, minutesAgo: id),
];

/// Only the recents calls work (favorites stay empty); anything else throws.
class FakeRecentsRepo implements AnimeRepo {
  final _live = StreamController<RecentsPage>.broadcast(sync: true);
  final saved = <RecentAnimeModel>[];
  final pageRequests = <DateTime>[];
  final limits = <int>[];
  int watchCalls = 0;
  Object? saveError;

  Future<List<RecentAnimeModel>> Function(DateTime before) onPage = (_) async =>
      [];

  bool get isWatched => _live.hasListener;

  /// Sends the newest page, from the server unless [isFromCache].
  void sendLive(List<RecentAnimeModel> animes, {bool isFromCache = false}) =>
      _live.add((animes: animes, isFromCache: isFromCache));

  Future<void> close() => _live.close();

  @override
  Stream<List<AnimeDetailsModel>> getAnimeFavorites() => const Stream.empty();

  @override
  Future<void> saveRecent(RecentAnimeModel anime) async {
    if (saveError case final error?) throw error;
    saved.add(anime);
  }

  @override
  Stream<RecentsPage> watchRecents({required int limit}) {
    watchCalls++;
    limits.add(limit);
    return _live.stream;
  }

  @override
  Future<List<RecentAnimeModel>> getRecentsBefore(
    DateTime before, {
    required int limit,
  }) {
    pageRequests.add(before);
    limits.add(limit);
    return onPage(before);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
