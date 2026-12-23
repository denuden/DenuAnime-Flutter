import 'package:denuanime/features/anime/domain/cubits/favorite_cubit.dart';
import 'package:denuanime/features/anime/domain/cubits/recents_cubit.dart';
import 'package:denuanime/features/anime/domain/repositories/anime_repo.dart';
import 'package:denuanime/features/anime/presentation/anime_details_view.dart';
import 'package:denuanime/features/anime/presentation/anime_favorites_view.dart';
import 'package:denuanime/features/anime/presentation/common/anime_favorite_button.dart';
import 'package:denuanime/features/anime/presentation/common/recents_grid_item.dart';
import 'package:denuanime/features/anime/presentation/common/recents_list_item.dart';
import 'package:denuanime/features/anime/presentation/common/screen_view_toggle.dart';
import 'package:denuanime/features/anime/presentation/recents_view.dart';
import 'package:denuanime/features/auth/domain/cubits/auth_cubit.dart';
import 'package:denuanime/features/auth/presentation/views/login_view.dart';
import 'package:denuanime/features/auth/presentation/views/register_view.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_auth_repo.dart';
import 'fake_recents_repo.dart';

void main() {
  late FakeRecentsRepo repo;

  Future<void> pumpRecents(
    WidgetTester tester, {
    bool isGuest = false,
    double textScale = 1,
    Widget? page,
  }) async {
    repo = FakeRecentsRepo();
    addTearDown(repo.close);
    final auth = AuthCubit(authRepo: FakeAuthRepo(isGuest ? null : testUser));
    addTearDown(auth.close);
    await tester.pump(); // the user arrives before the page opens
    await tester.pumpWidget(
      RepositoryProvider<AnimeRepo>.value(
        value: repo,
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: auth),
            BlocProvider(create: (_) => RecentsCubit(animeRepo: repo)),
            BlocProvider(create: (_) => FavoriteCubit(animeRepo: repo)),
          ],
          child: MaterialApp(
            theme: darkMode,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: page ?? RecentsView(onOpenMenu: () {}),
          ),
        ),
      ),
    );
  }

  void setScreen(WidgetTester tester, Size size) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
  }

  testWidgets('REC-6 switching grid and list reads nothing', (tester) async {
    await pumpRecents(tester);
    repo.sendLive(recentRange(1, 15));
    await tester.pump();
    expect(find.byType(RecentsGridItem), findsWidgets);

    await tester.tap(find.byIcon(Icons.list));
    await tester.pump();
    expect(find.byType(RecentsListItem), findsWidgets);
    expect(repo.watchCalls, 1);
    expect(repo.pageRequests, isEmpty);
  });

  testWidgets('REC-7 pull to refresh reads nothing', (tester) async {
    await pumpRecents(tester);
    repo.sendLive(recentRange(1, 15));
    await tester.pump();

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 500));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(repo.watchCalls, 1);
    expect(repo.pageRequests, isEmpty);
  });

  testWidgets('REC-8 items show title, score, season, year, no heart', (
    tester,
  ) async {
    await pumpRecents(tester);
    repo.sendLive([recent(1, minutesAgo: 0)]);
    await tester.pump();

    expect(find.text('Anime 1'), findsOneWidget);
    expect(find.text('9.2'), findsOneWidget);
    expect(find.text('FALL 2023'), findsOneWidget);
    expect(find.byIcon(Icons.schedule), findsOneWidget);
    expect(find.byType(FavoriteButton), findsNothing);
  });

  testWidgets('REC-10 no history shows the message and Explore', (
    tester,
  ) async {
    await pumpRecents(tester);
    repo.sendLive([]);
    await tester.pump();

    expect(find.text('No recents yet'), findsOneWidget);
    expect(find.text('Explore Anime'), findsOneWidget);
  });

  testWidgets('REC-4 a first page that leaves room loads the next one', (
    tester,
  ) async {
    setScreen(tester, const Size(1400, 2000));
    await pumpRecents(tester);
    repo.onPage = (_) async => recentRange(16, 20);
    repo.sendLive(recentRange(1, 15));
    await tester.pump();
    await tester.pump();
    expect(repo.pageRequests.length, 1);
  });

  testWidgets('REC-4 after a failure only Retry loads again', (tester) async {
    await pumpRecents(tester);
    repo.onPage = (_) async => throw Exception('offline');
    repo.sendLive(recentRange(1, 15));
    await tester.pump();

    final list = find.byType(CustomScrollView);
    for (var i = 0; i < 6; i++) {
      await tester.drag(list, const Offset(0, -900));
      await tester.pumpAndSettle();
    }
    expect(repo.pageRequests.length, 1);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(repo.pageRequests.length, 2);
  });

  testWidgets('REC-7 pull to refresh reads nothing on a tablet either', (
    tester,
  ) async {
    // all 15 fit within the load-more distance, but don't fill the screen
    setScreen(tester, const Size(1200, 1000));
    await pumpRecents(tester);
    repo.sendLive(recentRange(1, 15));
    await tester.pump();
    await tester.pump();
    expect(repo.pageRequests, isEmpty);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 500));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(repo.pageRequests, isEmpty);
  });

  for (final view in ['Grid', 'List']) {
    testWidgets(
      'REC-9 tapping a ${view.toLowerCase()} item opens its details',
      (tester) async {
        await pumpRecents(tester);
        repo.sendLive([recent(7, minutesAgo: 0)]);
        await tester.pump();
        await tester.tap(find.byTooltip('$view view'));
        await tester.pump();

        // the ink layer above the text takes the tap
        await tester.tap(find.text('Anime 7'), warnIfMissed: false);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(
          tester.widget<AnimeDetailsView>(find.byType(AnimeDetailsView)).id,
          7,
        );
      },
    );
  }

  testWidgets('REC-13 guests get a sign-in message and nothing is read', (
    tester,
  ) async {
    await pumpRecents(tester, isGuest: true);
    expect(repo.watchCalls, 0);
    expect(find.text('Try again'), findsNothing);

    await tester.tap(find.text('Sign in'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LoginView), findsOneWidget);
  });

  testWidgets('REC-13 guests get a sign-in message on Favorites too', (
    tester,
  ) async {
    await pumpRecents(
      tester,
      isGuest: true,
      page: AnimeFavoritesView(onOpenMenu: () {}),
    );
    expect(find.text("You're not signed in"), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('REC-14 offline with nothing cached says it is syncing', (
    tester,
  ) async {
    await pumpRecents(tester);
    repo.sendLive([], isFromCache: true);
    await tester.pump();
    expect(find.text('Syncing your history'), findsOneWidget);
    expect(find.text('Synced across devices'), findsNothing);
    expect(find.text('No recents yet'), findsNothing);
  });

  testWidgets('APP-15 the list header fits a small phone with large text', (
    tester,
  ) async {
    setScreen(tester, const Size(320, 640));
    await pumpRecents(tester, textScale: 2);
    repo.sendLive([recent(1, minutesAgo: 0)]);
    await tester.pump();
    expect(find.text('Synced across devices'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('REC-14 a slow sync tells the user to check the internet', (
    tester,
  ) async {
    await pumpRecents(tester);
    repo.sendLive([], isFromCache: true);
    await tester.pump();
    expect(find.textContaining('Check your internet'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    expect(find.textContaining('Check your internet'), findsOneWidget);

    repo.sendLive([recent(1, minutesAgo: 0)]);
    await tester.pump();
    expect(find.textContaining('Check your internet'), findsNothing);
  });

  testWidgets('REC-13 guests can go from Sign in to Create account', (
    tester,
  ) async {
    await pumpRecents(tester, isGuest: true);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterView), findsOneWidget);
    expect(find.byType(LoginView), findsNothing);
  });

  testWidgets('REC-13 guests see no grid/list switch', (tester) async {
    await pumpRecents(tester, isGuest: true);
    expect(find.byType(ScreenViewToggle), findsNothing);
    await pumpRecents(
      tester,
      isGuest: true,
      page: AnimeFavoritesView(onOpenMenu: () {}),
    );
    expect(find.byType(ScreenViewToggle), findsNothing);
  });

  testWidgets('REC-8 a grid item is one button with the title in it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpRecents(tester);
    repo.sendLive([recent(1, minutesAgo: 0)]);
    await tester.pump();
    final node = tester.getSemantics(find.byType(RecentsGridItem));
    expect(node.getSemanticsData().label, contains('Anime 1'));
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    semantics.dispose();
  });

  testWidgets('APP-15 the page title is not cut on a small phone', (
    tester,
  ) async {
    setScreen(tester, const Size(320, 640));
    await pumpRecents(tester, textScale: 2);
    final title = tester.renderObject<RenderParagraph>(find.text('Recents'));
    expect(title.didExceedMaxLines, isFalse);
    expect(
      tester.getRect(find.text('Recents')).right,
      lessThanOrEqualTo(tester.getRect(find.byType(ScreenViewToggle)).left),
    );
  });
}
