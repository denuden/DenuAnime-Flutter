import 'package:denuanime/utils/core/network/api_cache.dart';
import 'package:denuanime/features/character/data/response/get_character_details_response.dart';
import 'package:dio/dio.dart';

class CharacterApiDatasource {
  final Dio dio;

  CharacterApiDatasource(this.dio);

  Future<GetCharacterDetailsResponse> getCharacterDetails(
    int id, {
    bool refresh = false,
  }) async {
    final response = await dio.get<Map<String, dynamic>>(
      "/characters/$id/full",
      options: ApiCache.options(refresh: refresh),
    );

    return GetCharacterDetailsResponse.fromJson(
      response.data as Map<String, dynamic>,
    );
  }
}
