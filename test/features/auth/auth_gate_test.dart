import 'package:denuanime/features/anime/domain/cubits/anime_cubit.dart';
import 'package:denuanime/features/anime/domain/cubits/favorite_cubit.dart';
import 'package:denuanime/features/anime/domain/cubits/recents_cubit.dart';
import 'package:denuanime/features/anime/domain/entities/recent_anime_model.dart';
import 'package:denuanime/features/auth/domain/cubits/auth_cubit.dart';
import 'package:denuanime/features/auth/presentation/views/auth_gate.dart';
import 'package:denuanime/features/auth/presentation/views/landing_view.dart';
import 'package:denuanime/features/people/domain/cubits/people_cubit.dart';
import 'package:denuanime/features/people/domain/repositories/people_repo.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../anime/fake_recents_repo.dart';
import 'fake_auth_repo.dart';

class _FakePeopleRepo extends Fake implements PeopleRepo {}

void main() {
  testWidgets('REC-12 signing out clears the loaded history', (tester) async {
    final repo = FakeRecentsRepo();
    addTearDown(repo.close);
    final auth = FakeAuthRepo(testUser);
    final recents = RecentsCubit(animeRepo: repo);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AuthCubit(authRepo: auth)),
          BlocProvider(create: (_) => FavoriteCubit(animeRepo: repo)),
          BlocProvider(create: (_) => recents),
          BlocProvider(create: (_) => AnimeCubit(animeRepo: repo)),
          BlocProvider(
            create: (_) => PeopleCubit(peopleRepo: _FakePeopleRepo()),
          ),
        ],
        child: MaterialApp(theme: darkMode, home: const AuthGate()),
      ),
    );
    await tester.pump();
    recents.start();
    repo.sendLive(recentRange(1, 3));
    expect(recents.state.recents, isA<AsyncData<List<RecentAnimeModel>>>());

    auth.users.add(null);
    await tester.pump();
    await tester.pump();
    expect(find.byType(LandingView), findsOneWidget);
    expect(recents.state.recents, isA<AsyncIdle<List<RecentAnimeModel>>>());
    expect(repo.isWatched, isFalse);
  });
}
