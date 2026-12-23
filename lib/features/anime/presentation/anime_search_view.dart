import 'dart:async';

import 'package:denuanime/features/anime/data/request/search_anime_request.dart';
import 'package:denuanime/features/anime/domain/cubits/anime_cubit.dart';
import 'package:denuanime/features/anime/domain/cubits/anime_state.dart';
import 'package:denuanime/features/anime/presentation/anime_details_view.dart';
import 'package:denuanime/features/anime/presentation/common/anime_grid_item.dart';
import 'package:denuanime/features/common/presentation/custom_image_network.dart';
import 'package:denuanime/features/common/presentation/error_retry.dart';
import 'package:denuanime/features/common/presentation/skeleton/serach_anime_item_skeleton.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AnimeSearchView extends StatefulWidget {
  const AnimeSearchView({super.key});

  @override
  State<AnimeSearchView> createState() => _AnimeSearchViewState();
}

class _AnimeSearchViewState extends State<AnimeSearchView> {
  final SearchController searchController = SearchController();

  Timer? _searchTimer;
  final List<String> _previousSearches = [];
  static const _defaultRequest = SearchAnimeRequest(
    order_by: "score",
    limit: "50",
    sort: "desc",
  );
  // what is on screen now, so retry repeats the latest search
  SearchAnimeRequest _lastRequest = _defaultRequest;

  //?========= functions
  void _searchAnime(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    _lastRequest = SearchAnimeRequest(
      q: trimmed,
      order_by: "score",
      limit: "50",
      sort: "desc",
    );
    context.read<AnimeCubit>().searchAnime(_lastRequest);

    setState(() {
      _previousSearches.remove(trimmed);
      _previousSearches.insert(0, trimmed);
    });
  }

  void _clearSearch() {
    _searchTimer?.cancel();
    setState(() => _lastRequest = _defaultRequest);
    context.read<AnimeCubit>().searchAnime(_lastRequest);
  }

  void _onSearchChanged() {
    _searchTimer?.cancel();

    if (searchController.text.trim().isEmpty) {
      return;
    }

    _searchTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      _searchAnime(searchController.text);
    });
  }

  void _onNavigateToAnimeDetails(int id) {
    Navigator.of(context).push(AnimeDetailsView.route(id));
  }

  @override
  void initState() {
    super.initState();
    searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    searchController.removeListener(_onSearchChanged);
    _searchTimer?.cancel();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Quick Search"),
        actions: [
          SearchAnchor(
            viewHintText: "Search anime titles...",
            searchController: searchController,
            // full screen: the anchored popup left uncovered strips around it
            isFullScreen: true,
            textInputAction: TextInputAction.search,
            keyboardType: TextInputType.text,
            builder: (context, controller) {
              return IconButton(
                tooltip: 'Search',
                icon: const Icon(Icons.search),
                onPressed: () {
                  controller.openView();
                },
              );
            },
            viewLeading: IconButton(
              tooltip: 'Close',
              onPressed: () {
                searchController.clear();
                searchController.closeView(searchController.text);
              },
              icon: const Icon(Icons.close),
            ),
            viewTrailing: [
              IconButton(
                tooltip: 'Search',
                onPressed: () {
                  _searchAnime(searchController.text);
                  searchController.closeView(searchController.text);
                  searchController.clear();
                },
                icon: const Icon(Icons.search),
              ),
            ],
            viewOnSubmitted: (value) {
              _searchAnime(value);
              searchController.closeView(value);
              searchController.clear();
            },
            suggestionsBuilder: (context, controller) {
              final typed = controller.text.trim();
              if (typed.isNotEmpty) {
                return [
                  ListTile(
                    leading: const Icon(Icons.search),
                    title: Text('Search for "$typed"'),
                    onTap: () {
                      _searchAnime(typed);
                      searchController.closeView(typed);
                      searchController.clear();
                    },
                  ),
                ];
              }
              if (_previousSearches.isEmpty) {
                return const [
                  ListTile(
                    leading: Icon(Icons.search),
                    title: Text("Type an anime title and press search"),
                    subtitle: Text("Your recent searches will show here"),
                  ),
                ];
              }
              return _previousSearches.map((query) {
                return ListTile(
                  leading: const Icon(Icons.history),
                  title: Text(query),
                  onTap: () {
                    _searchAnime(query);
                    searchController.closeView(query);
                    searchController.clear();
                  },
                );
              }).toList();
            },
          ),
        ],
      ),
      body: SafeArea(
        // landscape: clear of the display cutout
        top: false,
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            //* active search, tap x to go back to the default list
            if (_lastRequest.q != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: InputChip(
                  label: Text(
                    'Results for "${_lastRequest.q}"',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onDeleted: _clearSearch,
                  deleteButtonTooltipMessage: 'Clear search',
                ),
              ),

            BlocBuilder<AnimeCubit, AnimeState>(
              buildWhen: (previous, current) =>
                  previous.animes != current.animes,
              builder: (context, state) {
                return switch (state.animes) {
                  AsyncIdle() || AsyncLoading() => Expanded(
                    child: GridView.builder(
                      gridDelegate: animeGridDelegate,
                      itemCount: 8,
                      itemBuilder: (context, index) =>
                          const SerachAnimeItemSkeleton(),
                    ),
                  ),

                  AsyncFailure(:final message) => Expanded(
                    child: ErrorRetry(
                      message: message,
                      onRetry: () =>
                          context.read<AnimeCubit>().searchAnime(_lastRequest),
                    ),
                  ),
                  AsyncData(:final value) when value.isEmpty => const Expanded(
                    child: EmptyMessage(
                      message: "No anime matches your search",
                    ),
                  ),
                  AsyncData(:final value) => Expanded(
                    child: GridView.builder(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      gridDelegate: animeGridDelegate,
                      itemCount: value.length,
                      itemBuilder: (context, index) {
                        final data = value[index];
                        return Card.filled(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadiusGeometry.circular(
                              AppRadius.card,
                            ),
                          ),
                          child: InkWell(
                            onTap: () {
                              _onNavigateToAnimeDetails(data.mal_id ?? -1);
                            },
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                //* === imgae
                                ClipRRect(
                                  borderRadius: BorderRadiusGeometry.circular(
                                    8,
                                  ),
                                  child: CustomImageNetwork(
                                    data.images?.jpg?.large_image_url ?? '',
                                    height: 350,
                                  ),
                                ),

                                //* ==== gradient black
                                const DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        Colors.black87,
                                      ],
                                      stops: [0.4, 1],
                                    ),
                                  ),
                                ),

                                //* ======= Anime titles
                                Positioned(
                                  left: 8,
                                  right: 8,
                                  bottom: 12,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        data.displayTitle,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleSmall,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.star,
                                            color: primary,
                                            size: 16,
                                          ),
                                          Text(
                                            data.scoreText,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  color: inversePrimary,
                                                ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              data.seasonText,
                                              textAlign: TextAlign.end,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,

                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    letterSpacing: 0.1,
                                                    color: inversePrimary,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                };
              },
            ),
          ],
        ),
      ),
    );
  }
}
