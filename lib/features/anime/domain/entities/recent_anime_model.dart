import 'package:cloud_firestore/cloud_firestore.dart';

/// The newest visits. From the phone's cache they can be incomplete or old.
typedef RecentsPage = ({List<RecentAnimeModel> animes, bool isFromCache});

/// One visited anime in the user's history.
class RecentAnimeModel {
  final int mal_id;
  final String? title;
  final String? image_url;
  final double? score;
  final String? season;
  final int? year;

  /// Set by the server on save, so it's null on an anime about to be saved.
  final DateTime? date_visited;

  /// Saved on this phone but not on the server yet, so [date_visited] is a
  /// guess.
  final bool isPending;

  const RecentAnimeModel({
    required this.mal_id,
    this.title,
    this.image_url,
    this.score,
    this.season,
    this.year,
    this.date_visited,
    this.isPending = false,
  });

  /// Reads documents in Firestore's order, newest first.
  ///
  /// A just-saved visit has no date until the server answers, and snapshots()
  /// has no "estimate" option, so the phone's clock stands in. Each one gets a
  /// slightly earlier time than the one above it, to keep that order.
  static List<RecentAnimeModel> listFromFirebase(
    Iterable<Map<String, dynamic>> docs,
  ) {
    final now = DateTime.now();
    return [
      for (final (i, json) in docs.indexed)
        RecentAnimeModel._fromFirebaseJson(
          json,
          now.subtract(Duration(milliseconds: i)),
        ),
    ];
  }

  factory RecentAnimeModel._fromFirebaseJson(
    Map<String, dynamic> json,
    DateTime estimate,
  ) {
    final visited = json['date_visited'] as Timestamp?;
    return RecentAnimeModel(
      mal_id: json['mal_id'] as int,
      title: json['title'] as String?,
      image_url: json['image_url'] as String?,
      score: (json['score'] as num?)?.toDouble(),
      season: json['season'] as String?,
      year: json['year'] as int?,
      date_visited: visited?.toDate() ?? estimate,
      isPending: visited == null,
    );
  }
}
