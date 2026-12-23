import 'dart:math' as math;

import 'package:denuanime/features/anime/data/request/favorite_anime_request.dart';
import 'package:denuanime/features/anime/domain/cubits/anime_cubit.dart';
import 'package:denuanime/features/anime/domain/cubits/favorite_cubit.dart';
import 'package:denuanime/features/anime/domain/cubits/favorite_state.dart';
import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/anime/domain/repositories/anime_repo.dart';
import 'package:denuanime/features/anime/presentation/anime_details_view.dart';
import 'package:denuanime/features/anime/presentation/anime_explore_view.dart';
import 'package:denuanime/features/anime/presentation/common/anime_grid_item.dart';
import 'package:denuanime/features/anime/presentation/common/favorites_list_item.dart';
import 'package:denuanime/features/anime/presentation/common/more_options.dart';
import 'package:denuanime/features/anime/presentation/common/screen_view_toggle.dart';
import 'package:denuanime/features/anime/presentation/common/synced_list_header.dart';
import 'package:denuanime/features/auth/domain/cubits/auth_cubit.dart';
import 'package:denuanime/features/auth/presentation/common/sign_in_message.dart';
import 'package:denuanime/features/common/presentation/error_retry.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AnimeFavoritesView extends StatefulWidget {
  final VoidCallback onOpenMenu;

  const AnimeFavoritesView({super.key, required this.onOpenMenu});

  @override
  State<AnimeFavoritesView> createState() => _AnimeFavoritesView();
}

class _AnimeFavoritesView extends State<AnimeFavoritesView> {
  //? =========== Variables
  ScreenView screenView = .grid;
  int _selectedIndex = 0;
  static const _filters = [
    "Recently Added",
    "Top score",
    "A-Z",
    "Watched",
    "Up Next",
  ];

  //? ============= function
  void _onNavigateToAnimeDetails(int id) {
    Navigator.of(context).push(AnimeDetailsView.route(id));
  }

  FavoriteAnimeRequest _request(
    AnimeDetailsModel data,
    bool isFav, {
    bool isUndo = false,
  }) {
    return FavoriteAnimeRequest(
      mal_id: data.mal_id ?? -1,
      title: (data.title_english ?? data.title) ?? "No Title",
      image_url: data.images?.jpg?.large_image_url ?? '',
      score: data.score ?? 0.0,
      season: data.season ?? '---',
      year: data.year ?? 00,
      isFav: isFav,
      restoreAddedAt: isUndo ? data.added_at_date : null,
      restoreWatchState: isUndo ? data.watch_state : null,
    );
  }

  void onAddToFavorites(AnimeDetailsModel data, bool isFav) {
    // grabbed now so Undo still works after leaving this screen
    final favoriteCubit = context.read<FavoriteCubit>();
    final messenger = ScaffoldMessenger.of(context);

    favoriteCubit.toggleFavorites(_request(data, isFav));

    //? the row is gone at once, also offline, so Undo shows at once too. It re-adds
    //? the anime with its old date and watch state. If the removal fails,
    //? MainShell's message replaces this one.
    if (!isFav) return;
    final title = data.title_english ?? data.title;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            title == null
                ? 'Removed from favorites'
                : 'Removed "$title" from favorites',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          behavior: SnackBarBehavior.floating,
          persist: false,
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => favoriteCubit.toggleFavorites(
              _request(data, false, isUndo: true),
            ),
          ),
        ),
      );
  }

  List<AnimeDetailsModel> _applyFilter(List<AnimeDetailsModel> list) {
    return switch (_selectedIndex) {
      1 => [...list]..sort((a, b) => (b.score ?? 0).compareTo(a.score ?? 0)),
      2 =>
        [...list]..sort(
          (a, b) => (a.title ?? '').toLowerCase().compareTo(
            (b.title ?? '').toLowerCase(),
          ),
        ),
      3 => list.where((a) => a.watch_state == Options.finished.name).toList(),
      4 => list.where((a) => a.watch_state == Options.unfinished.name).toList(),
      _ => list, // 0: Recently Added
    };
  }

  void _onNavigateToExplore() {
    Navigator.of(context).push(
      MaterialPageRoute<AnimeExploreView>(
        builder: (context) => BlocProvider(
          create: (context) => AnimeCubit(animeRepo: context.read<AnimeRepo>()),
          child: const AnimeExploreView(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final numberOfSaved = context.select((FavoriteCubit c) {
      return c.state.ids.length;
    });
    final isGuest = context.select((AuthCubit c) => c.state.user == null);

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        // shrinks beside the switch on small phones and with large text
        title: const FittedBox(fit: BoxFit.scaleDown, child: Text("Favorites")),
        //* =============== drawer
        leading: DrawerButton(onPressed: widget.onOpenMenu),
        actions: [
          if (!isGuest)
            ScreenViewToggle(
              selected: screenView,
              onChanged: (view) => setState(() => screenView = view),
            ),
          // keeps the toggle off the right screen edge
          const SizedBox(width: AppSpacing.sm),
        ],
      ),

      body: SafeArea(
        top: false,
        bottom: false,
        child: isGuest
            ? const SignInMessage(
                icon: Icons.favorite_outline,
                message: "Sign in to keep your favorite anime here.",
              )
            : _buildBody(numberOfSaved),
      ),
    );
  }

  Widget _buildBody(int numberOfSaved) {
    // landscape or large text: one row of chips leaves room for the list
    final isTight =
        MediaQuery.sizeOf(context).height < 500 ||
        MediaQuery.textScalerOf(context).scale(14) > 14 * 1.3;
    final chips = [
      for (final (i, label) in _filters.indexed)
        ChoiceChip(
          label: Text(label),
          selected: _selectedIndex == i,
          showCheckmark: false,
          selectedColor: primary,
          backgroundColor: Colors.transparent,
          labelStyle: TextStyle(
            color: _selectedIndex == i ? background : white,
          ),
          onSelected: (_) => setState(() => _selectedIndex = i),
        ),
    ];

    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          //*Header
          SyncedListHeader(label: "$numberOfSaved saved"),
          const SizedBox(height: 12),
          //*Chips
          if (isTight)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(spacing: 8, children: chips),
            )
          else
            Wrap(alignment: WrapAlignment.start, spacing: 8, children: chips),

          //* list
          const SizedBox(height: 16),
          BlocBuilder<FavoriteCubit, FavoriteState>(
            builder: (context, state) {
              return switch (state.favorites) {
                AsyncIdle() || AsyncLoading() => const Expanded(
                  child: Center(child: CircularProgressIndicator()),
                ),
                AsyncFailure(:final message) => Expanded(
                  child: ErrorRetry(
                    message: message,
                    onRetry: context.read<FavoriteCubit>().start,
                  ),
                ),

                AsyncData(:final value) when value.isEmpty => Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: BoxBorder.all(color: primary, width: 1),
                          ),
                          child: const Padding(
                            padding: EdgeInsetsGeometry.all(24),
                            child: Icon(Icons.favorite_outline, color: primary),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "No favorites yet",
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 16),

                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Text(
                            "Tap the heart on any anime to keep it here. Your list syncs to your account.",
                            style: Theme.of(context).textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          icon: const Icon(Icons.explore, color: background),
                          onPressed: () {
                            _onNavigateToExplore();
                          },
                          label: Text(
                            "Explore Anime",
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: background,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                AsyncData(:final value) => _buildFavorites(value),
              };
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFavorites(List<AnimeDetailsModel> all) {
    final visible = _applyFilter(all);
    final isGrid = screenView == ScreenView.grid;

    //? image 150 + padding, taller when the text is scaled up. Scales the
    //? text's own 14px: Android scales larger sizes less.
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final listRowHeight = math.max(168.0, 56 + 112 * textScale);
    const gridItemHeight =
        350.0; //?item height indicated in anime_grid_item.dart
    const gridRowHeight = gridItemHeight + 8; // + mainAxisSpacing
    const gap = 4.0; // crossAxisSpacing

    if (visible.isEmpty) {
      return Expanded(
        child: EmptyMessage(
          message: "No ${_filters[_selectedIndex]} anime yet",
          action: TextButton(
            onPressed: () => setState(() => _selectedIndex = 0),
            child: const Text("Show all"),
          ),
        ),
      );
    }

    return Expanded(
      child: LayoutBuilder(
        builder: (context, constraints) {
          // same rule as animeGridDelegate: 2 columns on phones, more if wider
          final columns = math.max(
            1,
            (constraints.maxWidth /
                    (animeGridDelegate.maxCrossAxisExtent + gap))
                .ceil(),
          );
          final colWidth =
              (constraints.maxWidth - gap * (columns - 1)) / columns;
          final rows = isGrid
              ? (visible.length / columns).ceil()
              : visible.length;
          final totalHeight = rows * (isGrid ? gridRowHeight : listRowHeight);

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            // keeps the last row off the home indicator
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom,
            ),
            child: SizedBox(
              height: totalHeight,
              child: Stack(
                children: [
                  for (final (i, anime) in visible.indexed)
                    AnimatedPositioned(
                      key: ValueKey('${screenView.name}-${anime.mal_id}'),
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeInOutCubic,
                      top: isGrid
                          ? (i ~/ columns) * gridRowHeight
                          : i * listRowHeight,
                      left: isGrid ? (i % columns) * (colWidth + gap) : 0,
                      width: isGrid ? colWidth : constraints.maxWidth,
                      height: isGrid ? gridItemHeight : listRowHeight,
                      child: isGrid
                          ? AnimeGridItem(
                              data: anime,
                              onNavigateToAnimeDetails:
                                  _onNavigateToAnimeDetails,
                              onAddtoFavorites: (isFav) =>
                                  onAddToFavorites(anime, isFav),
                              shouldShowOptions: true,
                            )
                          : FavoritesListItem(
                              animeDetailsModel: anime,
                              onTap: () =>
                                  _onNavigateToAnimeDetails(anime.mal_id ?? -1),
                              onPressedFavorite: (isFav) =>
                                  onAddToFavorites(anime, isFav),
                            ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
