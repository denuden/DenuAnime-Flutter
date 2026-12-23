import 'package:denuanime/features/anime/data/request/favorite_anime_request.dart';
import 'package:denuanime/features/anime/data/request/search_anime_request.dart';
import 'package:denuanime/features/anime/domain/cubits/anime_cubit.dart';
import 'package:denuanime/features/anime/domain/cubits/anime_state.dart';
import 'package:denuanime/features/anime/domain/cubits/favorite_cubit.dart';
import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/anime/presentation/anime_details_view.dart';
import 'package:denuanime/features/anime/presentation/common/anime_grid_item.dart';
import 'package:denuanime/features/common/presentation/error_retry.dart';
import 'package:denuanime/features/common/presentation/filter_anime_bottom_sheet.dart';
import 'package:denuanime/features/common/presentation/skeleton/serach_anime_item_skeleton.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:flutter/cupertino.dart';
import 'package:denuanime/features/common/presentation/refresh_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AnimeExploreView extends StatefulWidget {
  const AnimeExploreView({super.key});

  @override
  State<AnimeExploreView> createState() => _AnimeExploreViewState();
}

class _AnimeExploreViewState extends State<AnimeExploreView> {
  //* ======== variables
  SearchAnimeRequest? _requestHolder = const SearchAnimeRequest();
  final ScrollController _scrollController = ScrollController();

  //* ======= functions
  void _onNavigateToAnimeDetails(int id) {
    Navigator.of(context).push(AnimeDetailsView.route(id));
  }

  //? ============= function
  void onAddToFavorites(AnimeDetailsModel data, bool isFav) {
    context.read<FavoriteCubit>().toggleFavorites(
      FavoriteAnimeRequest(
        mal_id: data.mal_id ?? -1,
        title: (data.title_english ?? data.title) ?? "No Title",
        image_url: data.images?.jpg?.large_image_url ?? '',
        score: data.score ?? 0.0,
        season: data.season ?? '---',
        year: data.year ?? 00,
        isFav: isFav,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    context.read<AnimeCubit>().searchAnime(_requestHolder!);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 400) {
      // after a failure only the Retry button loads again
      final cubit = context.read<AnimeCubit>();
      if (!cubit.state.didLoadMoreFail) cubit.loadMoreAnime();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Explore"),
        actions: [
          IconButton(
            tooltip: 'Filter',
            style: const ButtonStyle(
              shape: WidgetStatePropertyAll(CircleBorder()),
            ),
            padding: const EdgeInsets.all(16),
            onPressed: () async {
              final SearchAnimeRequest? request =
                  await showModalBottomSheet<SearchAnimeRequest?>(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    backgroundColor: secondary,
                    builder: (context) {
                      return AnimeFilterBottomSheet(request: _requestHolder!);
                    },
                  );
              if (request != null) {
                _requestHolder = request;

                if (context.mounted) {
                  context.read<AnimeCubit>().searchAnime(_requestHolder!);
                }
              }
            },
            icon: const Icon(Icons.filter_alt),
          ),
        ],
      ),

      body: SafeArea(
        // landscape: clear of the display cutout
        top: false,
        bottom: false,
        child: BlocBuilder<AnimeCubit, AnimeState>(
          buildWhen: (p, c) =>
              p.animes != c.animes ||
              p.isLoadingMore != c.isLoadingMore ||
              p.didLoadMoreFail != c.didLoadMoreFail ||
              p.hasNextPage != c.hasNextPage,
          builder: (context, state) {
            return switch (state.animes) {
              AsyncIdle() || AsyncLoading() => GridView.builder(
                gridDelegate: animeGridDelegate,
                itemCount: 8,
                itemBuilder: (context, index) =>
                    const SerachAnimeItemSkeleton(),
              ),

              AsyncFailure(:final message) => ErrorRetry(
                message: message,
                onRetry: () =>
                    context.read<AnimeCubit>().searchAnime(_requestHolder!),
              ),

              AsyncData(:final value) when value.isEmpty => const EmptyMessage(
                message: "No animes found. Try changing the filters.",
              ),

              //? data list
              AsyncData(:final value) => CustomScrollView(
                controller: _scrollController,
                // bouncing is what makes pull-to-refresh work, also on Android
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  CupertinoSliverRefreshControl(
                    refreshTriggerPullDistance: 180,
                    onRefresh: () => refreshWithMessage(context, [
                      context.read<AnimeCubit>().searchAnime(
                        _requestHolder!,
                        refresh: true,
                      ),
                    ]),
                  ),

                  SliverGrid.builder(
                    gridDelegate: animeGridDelegate,
                    itemCount: value.length,
                    itemBuilder: (context, index) {
                      final data = value[index];
                      return AnimeGridItem(
                        data: data,
                        onNavigateToAnimeDetails: _onNavigateToAnimeDetails,
                        onAddtoFavorites: (isFav) {
                          onAddToFavorites(data, isFav);
                        },
                      );
                    },
                  ),

                  //* load-more spinner, under the grid
                  if (state.isLoadingMore)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(24).copyWith(
                          bottom: 24 + MediaQuery.paddingOf(context).bottom,
                        ),
                        child: const Center(child: CircularProgressIndicator()),
                      ),
                    )
                  else if (state.didLoadMoreFail)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm).copyWith(
                          bottom:
                              AppSpacing.sm +
                              MediaQuery.paddingOf(context).bottom,
                        ),
                        child: ErrorRetry(
                          message: '',
                          compact: true,
                          onRetry: context.read<AnimeCubit>().loadMoreAnime,
                        ),
                      ),
                    )
                  else if (!state.hasNextPage)
                    SliverToBoxAdapter(
                      child: Padding(
                        // extra bottom room keeps it off the home indicator
                        padding: const EdgeInsets.all(AppSpacing.lg).copyWith(
                          bottom:
                              AppSpacing.lg +
                              MediaQuery.paddingOf(context).bottom,
                        ),
                        child: Text(
                          "You've reached the end",
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ),
                ],
              ),
            };
          },
        ),
      ),
    );
  }
}
