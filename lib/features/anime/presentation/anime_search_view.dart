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
  late TextEditingController _searchController;

  Timer? _searchTimer;
  String _lastQuery = '';

  //?========= functions
  void searchAnime(String query) {
    context.read<AnimeCubit>().searchAnime(
      SearchAnimeRequest(
        q: query.trim(),
        order_by: "score",
        limit: "50",
        sort: "desc",
      ),
    );
  }

  void _loadDefault() {
    context.read<AnimeCubit>().searchAnime(
      const SearchAnimeRequest(order_by: "score", limit: "50", sort: "desc"),
    );
  }

  //? ===== listners
  void _onSearchChanged() {
    final query = _searchController.text.trim();
    // listener also fires on cursor moves, only react to real text changes
    if (query == _lastQuery) return;
    _lastQuery = query;
    _searchTimer?.cancel();

    if (query.isEmpty) {
      _loadDefault();
      return;
    }

    _searchTimer = Timer(const Duration(seconds: 2), () {
      final trimmedQuery = _searchController.text.trim();
      //call initial search
      context.read<AnimeCubit>().searchAnime(
        SearchAnimeRequest(q: trimmedQuery, limit: "50"),
      );
    });
  }

  void _onNavigateToAnimeDetails(int id) {
    Navigator.of(context).push(AnimeDetailsView.route(id));
  }

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Quick Search")),
      body: Column(
        children: [
          //*===== search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
            child: TextField(
              textInputAction: TextInputAction.search,
              onSubmitted: (value) {
                _searchTimer?.cancel();
                _searchTimer = null;

                searchAnime(value);
              },

              enableInlinePrediction: false,
              autocorrect: false,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(vertical: 4),
                hint: const Text("Search anime titles"),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: ListenableBuilder(
                  listenable: _searchController,
                  builder: (context, _) => _searchController.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          tooltip: 'Clear',
                          icon: const Icon(Icons.close),
                          onPressed: _searchController.clear,
                        ),
                ),

                filled: true,
                fillColor: Theme.of(context).colorScheme.secondary,

                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: textHint, width: 2),
                ),

                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: primary, width: 2),
                ),

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              controller: _searchController,
            ),
          ),

          BlocBuilder<AnimeCubit, AnimeState>(
            buildWhen: (previous, current) => previous.animes != current.animes,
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
                    onRetry: () => _lastQuery.isEmpty
                        ? _loadDefault()
                        : searchAnime(_lastQuery),
                  ),
                ),
                AsyncData(:final value) when value.isEmpty => const Expanded(
                  child: EmptyMessage(message: "No anime matches your search"),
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
                                borderRadius: BorderRadiusGeometry.circular(8),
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (data.title_english ?? data.title) ??
                                          'No english title',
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
                                          data.score?.toString() ?? '--',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(color: inversePrimary),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            "${data.season?.toUpperCase() ?? '--'}, ${data.year ?? '--'}",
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
    );
  }
}
