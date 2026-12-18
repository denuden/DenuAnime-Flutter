import 'dart:io';

import 'package:denuanime/features/common/entities/image_type_model.dart';
import 'package:denuanime/features/people/data/datasource/people_api_datasource.dart';
import 'package:denuanime/features/people/data/request/search_people_request.dart';
import 'package:denuanime/features/people/domain/entities/people_model.dart';
import 'package:denuanime/features/people/domain/repositories/people_repo.dart';

class PeopleApiRepoImpl implements PeopleRepo {
  final PeopleApiDatasource api;

  PeopleApiRepoImpl(this.api);

  @override
  Future<List<PeopleModel>> searchPeople(
    SearchPeopleRequest request, {
    bool refresh = false,
  }) async {
    final response = await api.searchPeople(request, refresh: refresh);

    if (response.data?.isNotEmpty == true && response.data != null) {
      return response.data ?? [];
    } else {
      throw const HttpException("No people found matching the details.");
    }
  }

  @override
  Future<PeopleModel> getPeopleDetails(int id, {bool refresh = false}) async {
    final response = await api.getPeopleDetails(id, refresh: refresh);

    if (response.data != null) {
      return response.data ?? const PeopleModel();
    } else {
      throw HttpException("No people found with id $id");
    }
  }

  @override
  Future<PeopleModel> getFullPeopleDetails(
    int id, {
    bool refresh = false,
  }) async {
    final response = await api.getFullPeopleDetails(id, refresh: refresh);

    if (response.data != null) {
      return response.data ?? const PeopleModel();
    } else {
      throw HttpException("No people found with id $id");
    }
  }

  @override
  Future<List<ImageTypeModel>> getPictures(
    int id, {
    bool refresh = false,
  }) async {
    final response = await api.getPictures(id, refresh: refresh);

    if (response.data != null && response.data?.isNotEmpty == true) {
      return response.data ?? [];
    } else {
      throw const HttpException("No pictures found");
    }
  }
}
