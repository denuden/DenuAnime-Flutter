// ignore_for_file: non_constant_identifier_names

import 'dart:math';

import 'package:denuanime/features/anime/data/request/favorite_anime_request.dart';
import 'package:denuanime/features/anime/data/request/get_anime_details_full_request.dart';
import 'package:denuanime/features/anime/domain/cubits/anime_cubit.dart';
import 'package:denuanime/features/anime/domain/cubits/anime_state.dart';
import 'package:denuanime/features/anime/domain/cubits/favorite_cubit.dart';
import 'package:denuanime/features/anime/domain/cubits/recents_cubit.dart';
import 'package:denuanime/features/anime/domain/entities/exception/unavailable_anime_exception.dart';
import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/anime/domain/entities/recent_anime_model.dart';
import 'package:denuanime/features/anime/domain/repositories/anime_repo.dart';
import 'package:denuanime/features/anime/presentation/common/anime_favorite_button.dart';
import 'package:denuanime/features/anime/presentation/common/external_info_section.dart';
import 'package:denuanime/features/anime/presentation/common/broadcast_section.dart';
import 'package:denuanime/features/anime/presentation/common/scores_section.dart';
import 'package:denuanime/features/anime/presentation/common/sypnosis_section.dart';
import 'package:denuanime/features/common/presentation/custom_image_network.dart';
import 'package:denuanime/features/common/presentation/error_retry.dart';
import 'package:denuanime/features/common/presentation/error_with_back_button.dart';
import 'package:denuanime/features/common/presentation/skeleton/anime_details_characters_items_skeleton.dart';
import 'package:denuanime/features/common/presentation/skeleton/anime_details_view_skeleton.dart';
import 'package:denuanime/features/main/presentation/common/genre_item.dart';
import 'package:denuanime/features/people/presentation/common/person_card_with_character_item.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/app_web_view.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:flutter/cupertino.dart';
import 'package:denuanime/features/common/presentation/refresh_snackbar.dart';
import 'package:denuanime/features/common/presentation/header_titles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:photo_opener/photo_opener.dart';

class AnimeDetailsView extends StatefulWidget {
  final int id;

  const AnimeDetailsView({super.key, required this.id});

  static Route<void> route(int id) {
    return MaterialPageRoute<void>(
      builder: (context) {
        return BlocProvider(
          create: (context) {
            return AnimeCubit(animeRepo: context.read<AnimeRepo>());
          },
          child: AnimeDetailsView(id: id),
        );
      },
    );
  }

  @override
  State<AnimeDetailsView> createState() => _AnimeDetailsViewState();
}

class _AnimeDetailsViewState extends State<AnimeDetailsView> {
  final ScrollController _controller = ScrollController();
  bool _showFab = false;
  bool _isVisitSaved = false;

  static const _shortCharacterCount = 10;
  bool _showAllCharacters = false;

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

  // Once per opening: pull-to-refresh loads the details again but isn't a new visit.
  void _saveVisit(AnimeDetailsModel data) {
    if (_isVisitSaved) return;
    _isVisitSaved = true;
    context.read<RecentsCubit>().saveVisit(
      RecentAnimeModel(
        mal_id: widget.id,
        title: data.title_english ?? data.title,
        image_url: data.images?.jpg?.large_image_url,
        score: data.score,
        season: data.season,
        year: data.year,
      ),
    );
  }

  List<Future<String?>> _load({bool refresh = false}) => [
    context.read<AnimeCubit>().getAnimeDetailsFull(
      GetAnimeDetailsFullRequest(id: widget.id),
      refresh: refresh,
    ),
    context.read<AnimeCubit>().getAnimeCharacters(
      GetAnimeDetailsFullRequest(id: widget.id),
      refresh: refresh,
    ),
  ];

  @override
  void initState() {
    _load();

    //* jump back to top
    _controller.addListener(() {
      final show = _controller.offset > 2000; // adjust threshold

      if (show != _showFab) {
        setState(() {
          _showFab = show;
        });
      }
    });

    super.initState();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  //*? ============ widget
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: _showFab
          ? FloatingActionButton(
              tooltip: 'Back to top',
              onPressed: () {
                _controller.animateTo(
                  0,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOut,
                );
              },
              child: const Icon(Icons.arrow_upward),
            )
          : null,
      body: BlocConsumer<AnimeCubit, AnimeState>(
        listenWhen: (p, c) => p.animeDetails != c.animeDetails,
        listener: (context, state) {
          if (state.animeDetails case AsyncData(:final value)) {
            _saveVisit(value);
          }
        },
        buildWhen: (p, c) => p.animeDetails != c.animeDetails,
        builder: (context, state) {
          return switch (state.animeDetails) {
            AsyncIdle() || AsyncLoading() => ErrorWithBackButton(
              child: AnimeDetailsViewSkeleton(isLoading: true),
            ),
            // not a loading problem, so no "Couldn't load this" or Try again
            AsyncFailure(message: UnavailableAnimeException.message) =>
              ErrorWithBackButton(
                // read out when it replaces the loading skeleton
                child: Semantics(
                  liveRegion: true,
                  child: const EmptyMessage(
                    message: UnavailableAnimeException.message,
                  ),
                ),
              ),
            AsyncFailure(:final message) => ErrorWithBackButton(
              child: ErrorRetry(message: message, onRetry: _load),
            ),
            AsyncData(:final value) => _buildContent(context, value),
          };
        },
      ),
    );
  }

  double get _headerHeight => min(350, MediaQuery.sizeOf(context).height * 0.7);

  //?================== main info
  Widget _buildContent(BuildContext context, AnimeDetailsModel animeDetails) {
    return Stack(
      children: [
        //* ======== body
        CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          controller: _controller,
          slivers: [
            //* ====== appbar
            SliverAppBar(
              centerTitle: false,
              // leaves room for the content in landscape
              expandedHeight: _headerHeight,
              pinned: true,
              backgroundColor: background,

              leading: BackButton(
                style: ButtonStyle(
                  backgroundColor: WidgetStatePropertyAll(
                    secondary.withValues(alpha: 0.5),
                  ),
                  iconColor: const WidgetStatePropertyAll(white),
                ),
              ),
              actions: [
                IconButton.filledTonal(
                  tooltip: 'View poster',
                  style: ButtonStyle(
                    backgroundColor: WidgetStatePropertyAll(
                      secondary.withValues(alpha: 0.5),
                    ),
                  ),
                  splashColor: white,
                  onPressed: () {
                    //? open photo
                    onOpenPhoto(
                      context: context,
                      images: [animeDetails.images?.jpg?.large_image_url ?? ''],
                      type: PhotoType.network,
                    );
                  },
                  icon: const Icon(Icons.open_in_full_rounded, color: white),
                ),

                FavoriteButton(
                  anime: animeDetails,
                  onPressed: (isFav) {
                    onAddToFavorites(animeDetails, isFav);
                  },
                ),
              ],

              //*===== appbar details
              flexibleSpace: LayoutBuilder(
                builder: (context, constraints) {
                  final currentHeight = constraints.maxHeight;

                  final isExpanded = currentHeight > kToolbarHeight + 100;
                  // 0 when expanded, 1 when fully collapsed (toolbar + status bar)
                  final collapse = HeaderTitles.collapseOf(
                    context,
                    currentHeight: currentHeight,
                    expandedHeight: _headerHeight,
                  );

                  return Stack(
                    fit: StackFit.expand,

                    children: [
                      CustomImageNetwork(
                        animeDetails.images?.jpg?.large_image_url ?? '',
                        height: 350,
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            // dark top keeps the status bar and app bar icons readable on bright art
                            colors: [
                              Colors.black54,
                              Colors.transparent,
                              Colors.transparent,
                              background,
                            ],
                            stops: [0, 0.25, 0.4, 1],
                          ),
                        ),
                      ),
                      // darkens the bar as it collapses so the status bar and title stay readable
                      IgnorePointer(
                        child: ColoredBox(
                          color: Colors.black.withValues(alpha: 0.6 * collapse),
                        ),
                      ),

                      //* anime name expanded
                      if (isExpanded)
                        HeaderTitles(
                          expandedHeight: _headerHeight,
                          collapse: collapse,
                          children: [
                            Text(
                              animeDetails.displayTitle,
                              style: Theme.of(context).textTheme.titleLarge,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              animeDetails.title_japanese ??
                                  'No japanese title',
                              style: Theme.of(context).textTheme.bodyMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              animeDetails.title ?? '---',
                              style: Theme.of(context).textTheme.bodyMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),

                      //* Collapsed title
                      if (!isExpanded)
                        Positioned(
                          left: 56 + MediaQuery.paddingOf(context).left,
                          right:
                              104 +
                              MediaQuery.paddingOf(
                                context,
                              ).right, // clear of the poster + favorite buttons
                          bottom: 12,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            // the bar's height is fixed, so its text is capped like
                            // AppBar's own title
                            child: MediaQuery.withClampedTextScaling(
                              maxScaleFactor: 1.34,
                              child: Text(
                                animeDetails.displayTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),

            //* --  refresher
            CupertinoSliverRefreshControl(
              refreshTriggerPullDistance: 180,
              onRefresh: () =>
                  refreshWithMessage(context, _load(refresh: true)),
            ),

            // landscape: content slivers stay clear of the cutout; the header stays full-bleed
            SliverSafeArea(
              top: false,
              bottom: false,
              sliver: SliverMainAxisGroup(
                slivers: [
                  //* ======= body
                  SliverToBoxAdapter(
                    child: Column(
                      children: [
                        //*= genre and  description
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            //* Genre
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.sm,
                                AppSpacing.sm,
                                AppSpacing.sm,
                                0,
                              ),
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: List.generate(
                                  animeDetails.genres?.length ?? 0,
                                  (index) => GenreItem(
                                    genre: animeDetails.genres![index],
                                    size: GenreItemSize.small,
                                    side: BorderSide.none,
                                    backgroundColor: primaryDark,
                                  ),
                                ),
                              ),
                            ),

                            //* Description
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                              ),
                              child: SypnosisSection(
                                synopsis:
                                    animeDetails.synopsis ?? 'Nondescript',
                              ),
                            ),

                            //* other info
                            _OtherInfo(context, animeDetails),

                            //* External info
                            const SizedBox(height: 24),
                            ExternalInfoSection(
                              data: animeDetails,
                              onTap: (url) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute<AppWebView>(
                                    builder: (_) => AppWebView(url: url),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),

                        //* anime characters
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.only(left: AppSpacing.sm),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  "Characters",
                                  style: Theme.of(
                                    context,
                                  ).textTheme.bodyLarge?.copyWith(color: white),
                                ),
                              ),
                              _CharactersToggle(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  BlocBuilder<AnimeCubit, AnimeState>(
                    buildWhen: (p, c) => p.characters != c.characters,
                    builder: (context, state) {
                      return switch (state.characters) {
                        AsyncIdle() || AsyncLoading() => SliverToBoxAdapter(
                          child: AnimeDetailsCharactersItemsSkeleton(
                            isLoading: true,
                          ),
                        ),
                        AsyncFailure(:final message) => SliverToBoxAdapter(
                          child: ErrorRetry(
                            message: message,
                            onRetry: () =>
                                context.read<AnimeCubit>().getAnimeCharacters(
                                  GetAnimeDetailsFullRequest(id: widget.id),
                                ),
                          ),
                        ),
                        AsyncData(:final value) when value.isEmpty =>
                          const SliverToBoxAdapter(
                            child: EmptyMessage(
                              message: "No characters listed yet",
                            ),
                          ),
                        AsyncData(:final value) => SliverList.builder(
                          itemCount: _showAllCharacters
                              ? value.length
                              : min(value.length, _shortCharacterCount),
                          itemBuilder: (context, index) =>
                              PersonCardWithCharacterItem(
                                animeCharactersModel: value[index],
                              ),
                        ),
                      };
                    },
                  ),
                ],
              ),
            ),

            // room under the last row so the back-to-top button doesn't cover it
            SliverToBoxAdapter(
              child: SizedBox(
                height: 88 + MediaQuery.paddingOf(context).bottom,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // hidden when the short list already shows everyone
  Widget _CharactersToggle() {
    return BlocBuilder<AnimeCubit, AnimeState>(
      buildWhen: (p, c) => p.characters != c.characters,
      builder: (context, state) {
        final count = switch (state.characters) {
          AsyncData(:final value) => value.length,
          _ => 0,
        };
        if (count <= _shortCharacterCount) return const SizedBox.shrink();
        return TextButton(
          onPressed: () =>
              setState(() => _showAllCharacters = !_showAllCharacters),
          child: Text(_showAllCharacters ? "Show less" : "See all"),
        );
      },
    );
  }

  //?================== other info
  Widget _OtherInfo(BuildContext context, AnimeDetailsModel animeDetails) {
    return Column(
      children: [
        //? dates
        SizedBox(
          width: double.infinity,
          child: Card.filled(
            color: tertiary,

            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  //* season and status
                  Text(
                    "${animeDetails.seasonText} \u2022 ${animeDetails.status?.toUpperCase() ?? 'No Updates'}",
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.4,
                      color: primaryLight,
                    ),
                  ),
                  const SizedBox(height: 4),
                  //* airing date
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Icon(Icons.calendar_month_outlined, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          animeDetails.aired?.string ?? 'Not aired',
                          style: Theme.of(
                            context,
                          ).textTheme.bodyMedium?.copyWith(color: white),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  //* scores and rankings
                  ScoresSection(animeDetails: animeDetails),

                  //* stars
                  const SizedBox(height: 12),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // 5 stars out of a 10 score so it fits small phones
                      RatingBarIndicator(
                        rating: (animeDetails.score ?? 0.0) / 2,
                        itemBuilder: (context, index) =>
                            const Icon(Icons.star, color: primary),
                        itemCount: 5,
                        itemSize: 28,
                      ),
                      const SizedBox(width: 4),
                      Text("(${animeDetails.scoreText})"),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),

        //* broadcast
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          child: BroadcastSection(animeDetails: animeDetails),
        ),
      ],
    );
  }
}
