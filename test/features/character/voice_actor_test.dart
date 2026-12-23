import 'dart:async';

import 'package:denuanime/features/character/domain/cubits/character_cubit.dart';
import 'package:denuanime/features/character/domain/entities/character_full_model.dart';
import 'package:denuanime/features/character/domain/repositories/character_repo.dart';
import 'package:denuanime/features/people/domain/entities/people_model.dart';
import 'package:denuanime/features/people/domain/repositories/people_repo.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:flutter_test/flutter_test.dart';

class _Characters extends Fake implements CharacterRepo {
  @override
  Future<CharacterFullModel> getCharacterDetails(
    int id, {
    bool refresh = false,
  }) async => CharacterFullModel.fromJson({
    'mal_id': id,
    'voices': [
      for (final person in [1, 2])
        {
          'language': 'Japanese',
          'person': {'mal_id': person},
        },
    ],
  });
}

class _People extends Fake implements PeopleRepo {
  final answers = <int, Completer<PeopleModel>>{};

  @override
  Future<PeopleModel> getPeopleDetails(int id, {bool refresh = false}) =>
      (answers[id] = Completer()).future;
}

void main() {
  test('APP-23 the last picked voice actor wins over a slow one', () async {
    final people = _People();
    final cubit = CharacterCubit(
      characterRepo: _Characters(),
      peopleRepo: people,
    );
    addTearDown(cubit.close);
    unawaited(cubit.loadCharacter(9));
    await pumpEventQueue();
    unawaited(cubit.selectVoiceActor(1));
    await pumpEventQueue();

    people.answers[2]!.complete(const PeopleModel(mal_id: 2));
    await pumpEventQueue();
    people.answers[1]!.complete(const PeopleModel(mal_id: 1));
    await pumpEventQueue();
    expect(cubit.state.selectedVoiceIndex, 1);
    expect(switch (cubit.state.selectedVoiceActor) {
      AsyncData(:final value) => value.mal_id,
      _ => null,
    }, 2);
  });
}
