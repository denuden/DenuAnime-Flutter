import 'package:denuanime/features/anime/domain/entities/adult_producers.dart';
import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/anime/domain/entities/genre_model.dart';
import 'package:denuanime/features/anime/domain/entities/producer_model.dart';

const _hentaiId = 12;
const _eroticaId = 49;

extension AdultAnime on AnimeDetailsModel {
  /// The API marks these by rating, by genre, or by both.
  bool get isAdult =>
      (rating ?? '').startsWith('Rx') ||
      (rating ?? '').startsWith('R+') ||
      (genres ?? const <GenreModel>[]).any((genre) => genre.isAdult) ||
      (explicit_genres ?? const <dynamic>[]).any(
        (genre) =>
            genre is Map<String, dynamic> && GenreModel.fromJson(genre).isAdult,
      );
}

extension AdultGenre on GenreModel {
  bool get isAdult => mal_id == _hentaiId || mal_id == _eroticaId;
}

extension AdultProducer on ProducerModel {
  bool get isAdult => adultProducerIds.contains(mal_id);
}
