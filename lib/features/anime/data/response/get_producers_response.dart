import 'package:denuanime/features/anime/domain/entities/producer_model.dart';

class GetProducersResponse {
  final List<ProducerModel>? data;

  const GetProducersResponse({this.data});

  factory GetProducersResponse.fromJson(Map<String, dynamic> json) {
    return GetProducersResponse(
      data: (json['data'] as List?)
          ?.map((e) => ProducerModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
