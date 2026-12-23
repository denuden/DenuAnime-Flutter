import 'dart:io';

import 'package:denuanime/features/people/data/request/search_people_request.dart';
import 'package:denuanime/features/people/domain/cubits/people_state.dart';
import 'package:denuanime/features/people/domain/repositories/people_repo.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:denuanime/utils/core/error_message.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PeopleCubit extends Cubit<PeopleState> {
  final PeopleRepo peopleRepo;

  PeopleCubit({required this.peopleRepo}) : super(const PeopleState());

  // drops responses from older searches that finish late
  int _searchId = 0;

  //* ================== search
  // Returns the reason when it failed, or null, like AnimeCubit's loads.
  Future<String?> searchPeople(
    SearchPeopleRequest request, {
    bool refresh = false,
  }) async {
    final id = ++_searchId;
    emit(state.copyWith(people: state.people.loading(refresh: refresh)));

    try {
      final result = await peopleRepo.searchPeople(request, refresh: refresh);
      if (isClosed || id != _searchId) return null;
      emit(state.copyWith(people: AsyncData(result)));
      return null;
    } catch (e) {
      if (isClosed || id != _searchId) return null;
      final message = e is HttpException ? e.message : errorMessage(e);
      emit(state.copyWith(people: state.people.failed(message)));
      return message;
    }
  }

  //* ================== details
  Future<void> getPeopleDetails(int id) async {
    emit(state.copyWith(personDetails: const AsyncLoading()));

    try {
      final result = await peopleRepo.getPeopleDetails(id);
      if (isClosed) return;
      emit(state.copyWith(personDetails: AsyncData(result)));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(personDetails: AsyncFailure(errorMessage(e))));
    }
  }

  Future<String?> getFullPeopleDetails(int id, {bool refresh = false}) async {
    emit(
      state.copyWith(
        personDetails: state.personDetails.loading(refresh: refresh),
        pictures: state.pictures.loading(refresh: refresh),
      ),
    );

    try {
      final result = await peopleRepo.getFullPeopleDetails(
        id,
        refresh: refresh,
      );
      if (isClosed) return null;
      emit(state.copyWith(personDetails: AsyncData(result)));
    } catch (e) {
      if (isClosed) return null;
      final message = errorMessage(e);
      emit(
        state.copyWith(
          personDetails: state.personDetails.failed(message),
          // nothing loads them now, so don't leave them loading
          pictures: state.pictures is AsyncData ? null : const AsyncIdle(),
        ),
      );
      return message;
    }

    return _loadPictures(id, refresh: refresh);
  }

  Future<String?> _loadPictures(int id, {bool refresh = false}) async {
    try {
      final result = await peopleRepo.getPictures(id, refresh: refresh);
      if (isClosed) return null;
      emit(state.copyWith(pictures: AsyncData(result)));
      return null;
    } catch (e) {
      if (isClosed) return null;
      final message = errorMessage(e);
      emit(state.copyWith(pictures: state.pictures.failed(message)));
      return message;
    }
  }
}
