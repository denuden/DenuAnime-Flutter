import 'dart:math' as math;

import 'package:denuanime/features/anime/domain/cubits/favorite_state.dart';
import 'package:denuanime/features/anime/domain/cubits/favorite_cubit.dart';
import 'package:denuanime/features/anime/presentation/anime_favorites_view.dart';
import 'package:denuanime/features/anime/presentation/recents_view.dart';
import 'package:denuanime/features/auth/domain/cubits/auth_cubit.dart';
import 'package:denuanime/features/auth/domain/cubits/auth_state.dart';
import 'package:denuanime/features/auth/presentation/views/login_view.dart';
import 'package:denuanime/features/common/presentation/dialog/show_loading_dialog.dart';
import 'package:denuanime/features/main/presentation/common/drawer_home.dart';
import 'package:denuanime/features/main/presentation/home_view.dart';
import 'package:denuanime/features/profile/presentation/profile_view.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Builds one drawer page. [onOpenMenu] opens the shared drawer.
typedef DrawerPageBuilder = Widget Function(VoidCallback onOpenMenu);

/// Owns the one drawer and keeps every opened page alive behind it.
class MainShell extends StatefulWidget {
  /// Same order as the items in [HomeDrawer].
  final List<DrawerPageBuilder> pages;

  const MainShell({super.key, this.pages = _defaultPages});

  static const List<DrawerPageBuilder> _defaultPages = [
    _home,
    _favorites,
    _recents,
  ];

  static Widget _home(VoidCallback onOpenMenu) =>
      HomeView(onOpenMenu: onOpenMenu);
  static Widget _favorites(VoidCallback onOpenMenu) =>
      AnimeFavoritesView(onOpenMenu: onOpenMenu);
  static Widget _recents(VoidCallback onOpenMenu) =>
      RecentsView(onOpenMenu: onOpenMenu);

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  //? =========== variables
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;
  bool _isDrawerOpen = false;

  // null until the page is first opened, so unopened pages load nothing.
  // Keeping the same widget also stops shell rebuilds from reaching the pages.
  late final List<Widget?> _openedPages = List.filled(
    widget.pages.length,
    null,
  );

  // One per page: with the route's shared controller, an iOS status bar tap
  // would scroll the hidden pages to the top too.
  late final List<ScrollController> _scrollControllers = List.generate(
    widget.pages.length,
    (_) => ScrollController(),
  );

  //for loading dialog (used in: signing out)
  Route<void>? _loadingRoute;

  //? ============ functions
  void _openDrawer() => _scaffoldKey.currentState?.openDrawer();
  void _closeDrawer() => _scaffoldKey.currentState?.closeDrawer();

  void _onMenuSelection(int index) {
    setState(() => _selectedIndex = index);
    _closeDrawer();
  }

  void _onSignIn() {
    // the snackbar's button can outlive this page
    if (!mounted) return;
    _closeDrawer();
    Navigator.of(
      context,
    ).push(MaterialPageRoute<LoginView>(builder: (_) => const LoginView()));
  }

  void _openProfile() {
    _closeDrawer();
    Navigator.of(
      context,
    ).push(MaterialPageRoute<ProfileView>(builder: (_) => const ProfileView()));
  }

  void _onSubmissionChanged(BuildContext context, AuthState state) {
    final submission = state.submission;
    if (submission is AsyncLoading) {
      // a guest signing in from the login page above this one
      if (state.user == null) return;
      _loadingRoute = showLoadingDialog(context, message: 'Signing out...');
      return;
    }

    final route = _loadingRoute;
    if (route == null) return;
    hideLoadingDialog(route);
    _loadingRoute = null;

    if (submission case AsyncFailure(:final message)) {
      // the open drawer would cover the snackbar
      _closeDrawer();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  // Here and not on each page, so it shows wherever the heart was tapped.
  void _onFavoriteChanged(BuildContext context, Async<void> result) {
    if (result is! AsyncFailure<void>) return;
    final isGuest = context.read<AuthCubit>().state.user == null;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        isGuest
            ? SnackBar(
                content: const Text("Sign in to save favorites"),
                persist: false,
                action: SnackBarAction(label: "Sign in", onPressed: _onSignIn),
              )
            : SnackBar(content: Text(result.message)),
      );
  }

  @override
  void dispose() {
    for (final controller in _scrollControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    //* gets users
    final user = context.select((AuthCubit cubit) => cubit.state.user);

    _openedPages[_selectedIndex] ??= widget.pages[_selectedIndex](_openDrawer);

    return PopScope(
      // back closes the drawer, then returns to Home, then leaves the app
      canPop: _selectedIndex == 0 && !_isDrawerOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_isDrawerOpen) {
          _closeDrawer();
        } else {
          setState(() => _selectedIndex = 0);
        }
      },
      child: MultiBlocListener(
        listeners: [
          BlocListener<AuthCubit, AuthState>(
            listenWhen: (previous, current) =>
                previous.submission != current.submission,
            listener: _onSubmissionChanged,
          ),
          BlocListener<FavoriteCubit, FavoriteState>(
            listenWhen: (previous, current) =>
                previous.addFavorite != current.addFavorite,
            listener: (context, state) =>
                _onFavoriteChanged(context, state.addFavorite),
          ),
          BlocListener<FavoriteCubit, FavoriteState>(
            listenWhen: (previous, current) =>
                previous.toggleWatchState != current.toggleWatchState,
            listener: (context, state) =>
                _onFavoriteChanged(context, state.toggleWatchState),
          ),
        ],
        child: PrimaryScrollController(
          controller: _scrollControllers[_selectedIndex],
          child: Scaffold(
            key: _scaffoldKey,
            // Android's back gesture owns the very edge, so the swipe area
            // reaches 20 (Flutter's default) past it
            drawerEdgeDragWidth:
                20 +
                math.max(
                  MediaQuery.systemGestureInsetsOf(context).left,
                  MediaQuery.paddingOf(context).left,
                ),
            onDrawerChanged: (isOpen) => setState(() => _isDrawerOpen = isOpen),
            //* =============== drawer
            drawer: HomeDrawer(
              selected: _selectedIndex,
              onSelect: _onMenuSelection,
              onSignOut: () => context.read<AuthCubit>().signOut(),
              onSignIn: user == null ? _onSignIn : null,
              onOpenProfile: user == null ? null : _openProfile,
              name: user == null ? 'Guest' : user.name ?? 'No display name',
              email: user == null
                  ? 'Not signed in'
                  : user.email ?? "Email not found",
              photo: user?.photo,
            ),
            //* =============== pages
            body: IndexedStack(
              index: _selectedIndex,
              sizing: StackFit.expand,
              children: [
                for (final (i, page) in _openedPages.indexed)
                  TickerMode(
                    enabled: i == _selectedIndex,
                    child: PrimaryScrollController(
                      controller: _scrollControllers[i],
                      child: page ?? const SizedBox.shrink(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
