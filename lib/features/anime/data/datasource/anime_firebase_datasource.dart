import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:denuanime/features/anime/data/request/favorite_anime_request.dart';
import 'package:denuanime/features/anime/data/request/toggle_watch_state_request.dart';
import 'package:denuanime/features/anime/domain/entities/exception/add_favorite_exception.dart';
import 'package:denuanime/features/anime/domain/entities/exception/no_user_exception.dart';
import 'package:denuanime/features/anime/domain/entities/recent_anime_model.dart';
import 'package:denuanime/utils/core/error_message.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AnimeFirebaseDatasource {
  final FirebaseFirestore firebaseFirestore;
  final FirebaseAuth firebaseAuth;

  AnimeFirebaseDatasource(this.firebaseFirestore, this.firebaseAuth);

  Future<void> toggleFavorite(FavoriteAnimeRequest request) async {
    final currentUser = firebaseAuth.currentUser ?? (throw NoUserException());

    try {
      final favoritesCollection = "favorites";
      final usersCollection = "users";

      final todayTimeStamp = FieldValue.serverTimestamp();

      final docRef = firebaseFirestore
          .collection(usersCollection)
          .doc(currentUser.uid)
          .collection(favoritesCollection)
          .doc((request.mal_id).toString());

      if (request.isFav) {
        //means i clicked the button. so if true -> click - goes false -> then should delete
        await docRef.delete().timeout(const Duration(seconds: 10));
      } else {
        await docRef
            .set({
              'mal_id': request.mal_id,
              'title': request.title,
              'image_url': request.image_url,
              'score': request.score,
              'season': request.season,
              'year': request.year,
              'added_at': request.restoreAddedAt == null
                  ? todayTimeStamp
                  : Timestamp.fromDate(request.restoreAddedAt!),
              'watch_state': request.restoreWatchState,
            })
            .timeout(const Duration(seconds: 10));
      }
    } on TimeoutException {
      throw FavoriteException(
        "You're offline. It will be added once you're online",
      );
    } on FirebaseException catch (e) {
      throw FavoriteException(e.message ?? "Failed to add favorite");
    } catch (e) {
      throw FavoriteException(errorMessage(e));
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getAnimeList() {
    final currentUser = firebaseAuth.currentUser ?? (throw NoUserException());

    return firebaseFirestore
        .collection("users")
        .doc(currentUser.uid)
        .collection("favorites")
        .orderBy("added_at", descending: true)
        .snapshots();
  }

  Future<void> toggleWatchState(ToggleWatchStateRequest request) async {
    final currentUser = firebaseAuth.currentUser ?? (throw NoUserException());

    try {
      final favoritesCollection = "favorites";
      final usersCollection = "users";

      final docRef = firebaseFirestore
          .collection(usersCollection)
          .doc(currentUser.uid)
          .collection(favoritesCollection)
          .doc((request.mal_id).toString());

      await docRef
          .update({"watch_state": request.watch_state})
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw FavoriteException(
        "You're offline. It will be updated once you're online",
      );
    } on FirebaseException catch (e) {
      throw FavoriteException(e.message ?? "Failed to toggle watch state");
    } catch (e) {
      throw FavoriteException(errorMessage(e));
    }
  }

  //* ============= recents
  // Top-level collection: one doc per user and anime, so a revisit overwrites
  // the same doc and no read is needed first.
  Future<void> saveRecent(RecentAnimeModel anime) async {
    final currentUser = firebaseAuth.currentUser ?? (throw NoUserException());

    await firebaseFirestore
        .collection("recents")
        .doc("${currentUser.uid}_${anime.mal_id}")
        .set({
          'userId': currentUser.uid,
          'mal_id': anime.mal_id,
          'title': anime.title,
          'image_url': anime.image_url,
          'score': anime.score,
          'season': anime.season,
          'year': anime.year,
          'date_visited': FieldValue.serverTimestamp(),
        });
  }

  Query<Map<String, dynamic>> _recentsQuery(int limit) {
    final currentUser = firebaseAuth.currentUser ?? (throw NoUserException());

    return firebaseFirestore
        .collection("recents")
        .where("userId", isEqualTo: currentUser.uid)
        .orderBy("date_visited", descending: true)
        .limit(limit);
  }

  // Metadata changes too: when the cached answer is already right, they are the
  // only sign that the server has confirmed it. They cost no extra reads.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchRecents({
    required int limit,
  }) => _recentsQuery(limit).snapshots(includeMetadataChanges: true);

  // Server only: offline, the cache could answer with a short page, which
  // would look like the end of the history.
  Future<QuerySnapshot<Map<String, dynamic>>> getRecentsBefore(
    DateTime before, {
    required int limit,
  }) => _recentsQuery(limit)
      .startAfter([Timestamp.fromDate(before)])
      .get(const GetOptions(source: Source.server));
}
