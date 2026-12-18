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
  Future<void> searchPeople(
    SearchPeopleRequest request, {
    bool refresh = false,
  }) async {
    final id = ++_searchId;
    emit(state.copyWith(people: const AsyncLoading()));

    try {
      final result = await peopleRepo.searchPeople(request, refresh: refresh);
      if (isClosed || id != _searchId) return;
      emit(state.copyWith(people: AsyncData(result)));
    } on HttpException catch (e) {
      if (isClosed || id != _searchId) return;
      emit(state.copyWith(people: AsyncFailure(e.message)));
    } catch (e) {
      if (isClosed || id != _searchId) return;
      emit(state.copyWith(people: AsyncFailure(errorMessage(e))));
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

  Future<void> getFullPeopleDetails(int id, {bool refresh = false}) async {
    emit(
      state.copyWith(
        personDetails: const AsyncLoading(),
        pictures: const AsyncLoading(),
      ),
    );

    try {
      final result = await peopleRepo.getFullPeopleDetails(
        id,
        refresh: refresh,
      );
      if (isClosed) return;
      emit(state.copyWith(personDetails: AsyncData(result)));
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          personDetails: AsyncFailure(errorMessage(e)),
          pictures: const AsyncIdle(),
        ),
      );
      return;
    }

    await _loadPictures(id, refresh: refresh);
  }

  Future<void> _loadPictures(int id, {bool refresh = false}) async {
    try {
      final result = await peopleRepo.getPictures(id, refresh: refresh);
      if (isClosed) return;
      emit(state.copyWith(pictures: AsyncData(result)));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(pictures: AsyncFailure(errorMessage(e))));
    }
  }
}
