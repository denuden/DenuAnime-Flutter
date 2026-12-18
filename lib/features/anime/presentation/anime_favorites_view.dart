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
import 'package:denuanime/features/common/presentation/error_retry.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AnimeFavoritesView extends StatefulWidget {
  final Widget drawer;

  const AnimeFavoritesView({super.key, required this.drawer});

  @override
  State<AnimeFavoritesView> createState() => _AnimeFavoritesView();
}

enum ScreenView { list, grid }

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

  Future<void> onAddToFavorites(AnimeDetailsModel data, bool isFav) async {
    // grabbed before the await so Undo still works after leaving this screen
    final favoriteCubit = context.read<FavoriteCubit>();
    final messenger = ScaffoldMessenger.of(context);

    final ok = await favoriteCubit.toggleFavorites(_request(data, isFav));

    //? removed for real: offer Undo, which re-adds it with its old date and watch state
    if (!isFav || !ok) return;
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

    return Scaffold(
      drawer: widget.drawer,

      appBar: AppBar(
        centerTitle: false,
        title: const Text("Favorites"),
        //* =============== drawer
        actions: [
          SegmentedButton<ScreenView>(
            style: ButtonStyle(
              backgroundColor: WidgetStateProperty.resolveWith<Color?>((
                states,
              ) {
                if (states.contains(WidgetState.selected)) return primary;
                return Colors.transparent;
              }),
              foregroundColor: WidgetStateProperty.resolveWith<Color?>((
                states,
              ) {
                if (states.contains(WidgetState.selected)) return background;
                return white;
              }),
            ),
            segments: const <ButtonSegment<ScreenView>>[
              ButtonSegment<ScreenView>(
                value: ScreenView.grid,
                tooltip: 'Grid view',
                icon: Icon(Icons.grid_view),
              ),
              ButtonSegment<ScreenView>(
                value: ScreenView.list,
                tooltip: 'List view',
                icon: Icon(Icons.list),
              ),
            ],
            selected: <ScreenView>{screenView},
            onSelectionChanged: (Set<ScreenView> newSelection) {
              setState(() {
                screenView = newSelection.first;
              });
            },
          ),
          // keeps the toggle off the right screen edge
          const SizedBox(width: AppSpacing.sm),
        ],
      ),

      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            //*Header
            Row(
              children: [
                Text(
                  "$numberOfSaved saved",
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: inversePrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                const Text("Synced across devices"),
              ],
            ),
            const SizedBox(height: 12),
            //*Chips
            Wrap(
              alignment: WrapAlignment.start,
              spacing: 8,
              children: [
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
              ],
            ),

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
                              child: Icon(
                                Icons.favorite_outline,
                                color: primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "No favorites yet",
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 16),

                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                            ),
                            child: Text(
                              "Tap the heart on any anime to keep it here. Your list syncs to your account.",
                              style: Theme.of(context).textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 24),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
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
      ),
    );
  }

  Widget _buildFavorites(List<AnimeDetailsModel> all) {
    final visible = _applyFilter(all);
    final isGrid = screenView == ScreenView.grid;

    //? image 150 + padding, taller when the text is scaled up
    final listRowHeight = math.max(
      168.0,
      MediaQuery.textScalerOf(context).scale(140) + 8,
    );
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
          final colWidth = (constraints.maxWidth - gap) / 2;
          final rows = isGrid ? (visible.length / 2).ceil() : visible.length;
          final totalHeight = rows * (isGrid ? gridRowHeight : listRowHeight);

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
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
                          ? (i ~/ 2) * gridRowHeight
                          : i * listRowHeight,
                      left: isGrid ? (i % 2) * (colWidth + gap) : 0,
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
