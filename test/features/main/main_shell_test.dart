import 'package:denuanime/features/anime/data/request/favorite_anime_request.dart';
import 'package:denuanime/features/anime/data/request/toggle_watch_state_request.dart';
import 'package:denuanime/features/anime/domain/cubits/favorite_cubit.dart';
import 'package:denuanime/features/anime/domain/entities/exception/add_favorite_exception.dart';
import 'package:denuanime/features/auth/domain/cubits/auth_cubit.dart';
import 'package:denuanime/features/auth/domain/entities/auth_failure.dart';
import 'package:denuanime/features/auth/presentation/views/login_view.dart';
import 'package:denuanime/features/main/presentation/main_shell.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../anime/fake_favorites_repo.dart';
import '../auth/fake_auth_repo.dart';

/// A scrollable page that reports when it is first built.
class _Page extends StatefulWidget {
  final String name;
  final VoidCallback onOpenMenu;
  final VoidCallback onInit;

  const _Page(this.name, this.onOpenMenu, this.onInit);

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: DrawerButton(onPressed: widget.onOpenMenu),
      title: Text('${widget.name} page'),
    ),
    body: ListView.builder(
      itemCount: 100,
      itemBuilder: (_, i) =>
          SizedBox(height: 50, child: Text('${widget.name} $i')),
    ),
  );
}

void main() {
  late FakeAuthRepo auth;
  late FakeFavoritesRepo favoritesRepo;
  late FavoriteCubit favorites;
  late List<String> loaded;

  Future<void> pumpShell(WidgetTester tester, {bool isGuest = false}) async {
    auth = FakeAuthRepo(isGuest ? null : testUser);
    favoritesRepo = FakeFavoritesRepo();
    favorites = FavoriteCubit(animeRepo: favoritesRepo);
    addTearDown(favorites.close);
    loaded = [];
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AuthCubit(authRepo: auth)),
          BlocProvider.value(value: favorites),
        ],
        child: MaterialApp(
          theme: darkMode,
          home: MainShell(
            pages: [
              for (final name in ['H', 'F', 'R'])
                (openMenu) => _Page(name, openMenu, () => loaded.add(name)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byType(DrawerButton));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String item) async {
    await openMenu(tester);
    await tester.tap(find.widgetWithText(ListTile, item));
    await tester.pumpAndSettle();
  }

  testWidgets('NAV-1 the new page is there while the drawer still closes', (
    tester,
  ) async {
    await pumpShell(tester);
    await openMenu(tester);
    await tester.tap(find.widgetWithText(ListTile, 'Favorites'));
    await tester.pump();

    expect(find.text('F page'), findsOneWidget);
    expect(find.text('H page'), findsNothing);
    expect(find.byType(Drawer), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(Drawer), findsNothing);
  });

  testWidgets('NAV-2 a page keeps its scroll position', (tester) async {
    await pumpShell(tester);
    await tester.drag(find.text('H 5'), const Offset(0, -1000));
    await tester.pumpAndSettle();
    expect(find.text('H 0'), findsNothing);

    await choose(tester, 'Favorites');
    expect(find.text('F 0'), findsOneWidget);
    await choose(tester, 'Home');
    expect(find.text('H page'), findsOneWidget);
    expect(find.text('H 0'), findsNothing);
  });

  testWidgets('NAV-3 back closes the drawer, then goes Home, then leaves', (
    tester,
  ) async {
    await pumpShell(tester);
    await choose(tester, 'Recents');
    await openMenu(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(Drawer), findsNothing);
    expect(find.text('R page'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('H page'), findsOneWidget);

    final scope = tester.widget<PopScope<Object?>>(
      find.byWidgetPredicate((w) => w is PopScope).first,
    );
    expect(scope.canPop, isTrue);
  });

  testWidgets('NAV-4 sign-out dialog and error show from another page', (
    tester,
  ) async {
    await pumpShell(tester);
    await choose(tester, 'Favorites');
    await openMenu(tester);
    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Sign out'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Signing out...'), findsOneWidget);

    auth.signOutResult.completeError(const AuthFailure("Couldn't sign out."));
    await tester.pump();
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.text('Signing out...'), findsNothing);
    expect(find.text("Couldn't sign out."), findsOneWidget);
  });

  testWidgets('NAV-5 a page is built only when first opened', (tester) async {
    await pumpShell(tester);
    expect(loaded, ['H']);
    await choose(tester, 'Recents');
    await choose(tester, 'Home');
    await choose(tester, 'Recents');
    expect(loaded, ['H', 'R']);
  });

  testWidgets('NAV-6 guests see Guest and a Sign in button', (tester) async {
    await pumpShell(tester, isGuest: true);
    await openMenu(tester);
    expect(find.text('Guest'), findsOneWidget);
    expect(find.byTooltip('Sign out'), findsNothing);

    await tester.tap(find.byTooltip('Sign in'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginView), findsOneWidget);
  });

  testWidgets('NAV-6 a guest signing in never sees "Signing out..."', (
    tester,
  ) async {
    await pumpShell(tester, isGuest: true);
    tester.element(find.byType(MainShell)).read<AuthCubit>().signInWithGoogle();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Signing out...'), findsNothing);
  });

  testWidgets(
    'NAV-7 a swipe just inside the back gesture area opens the menu',
    (tester) async {
      tester.view.systemGestureInsets = FakeViewPadding(
        left: 30 * tester.view.devicePixelRatio,
      );
      addTearDown(tester.view.reset);
      await pumpShell(tester);
      await tester.dragFrom(const Offset(40, 300), const Offset(300, 0));
      await tester.pumpAndSettle();
      expect(find.byType(Drawer), findsOneWidget);
    },
  );

  const request = FavoriteAnimeRequest(
    mal_id: 1,
    title: 'One',
    image_url: '',
    score: 0,
    season: '---',
    year: 0,
    isFav: false,
  );

  testWidgets('APP-18 a guest who taps a heart is asked to sign in', (
    tester,
  ) async {
    await pumpShell(tester, isGuest: true);
    favoritesRepo.error = Exception('no user');
    await favorites.toggleFavorites(request);
    await tester.pumpAndSettle();
    expect(find.text('Sign in to save favorites'), findsOneWidget);

    await tester.tap(find.widgetWithText(SnackBarAction, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginView), findsOneWidget);
  });

  testWidgets('APP-18 a watch state that failed says so', (tester) async {
    await pumpShell(tester);
    favoritesRepo.error = FavoriteException('It failed');
    await favorites.toggleWatchState(
      ToggleWatchStateRequest(mal_id: 1, watch_state: 'finished'),
    );
    await tester.pumpAndSettle();
    expect(find.text('It failed'), findsOneWidget);
  });

  testWidgets('APP-18 a failed favorite says so', (tester) async {
    await pumpShell(tester);
    favoritesRepo.error = FavoriteException('It failed');
    await favorites.toggleFavorites(request);
    await tester.pumpAndSettle();
    expect(find.text('It failed'), findsOneWidget);
  });
}
