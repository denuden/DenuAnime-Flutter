// ignore_for_file: non_constant_identifier_names

import 'package:denuanime/features/anime/data/request/favorite_anime_request.dart';
import 'package:denuanime/features/anime/data/request/get_recommendations_request.dart';
import 'package:denuanime/features/anime/data/request/search_anime_request.dart';
import 'package:denuanime/features/anime/domain/cubits/favorite_cubit.dart';
import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/anime/domain/entities/recent_episodes_model.dart';
import 'package:denuanime/features/anime/domain/repositories/anime_repo.dart';
import 'package:denuanime/features/anime/presentation/anime_details_view.dart';
import 'package:denuanime/features/anime/presentation/anime_explore_view.dart';
import 'package:denuanime/features/anime/presentation/anime_search_view.dart';
import 'package:denuanime/features/anime/presentation/anime_favorites_view.dart';
import 'package:denuanime/features/anime/presentation/common/anime_horizontal_card_item.dart';
import 'package:denuanime/features/anime/presentation/common/anime_carousel_item.dart';
import 'package:denuanime/features/auth/domain/cubits/auth_cubit.dart';
import 'package:denuanime/features/auth/domain/cubits/auth_state.dart';
import 'package:denuanime/features/common/presentation/dialog/show_loading_dialog.dart';
import 'package:denuanime/features/common/presentation/error_retry.dart';
import 'package:denuanime/features/common/presentation/skeleton/home_carousel_items_skeleton.dart';
import 'package:denuanime/features/common/presentation/skeleton/home_genre_items_skeleton.dart';
import 'package:denuanime/features/common/presentation/skeleton/home_people_items_skeleton.dart';
import 'package:denuanime/features/common/presentation/skeleton/home_recommendation_items_skeleton.dart';
import 'package:denuanime/features/common/presentation/skeleton/home_schedules_item_skeleton.dart';
import 'package:denuanime/features/main/presentation/common/drawer_home.dart';
import 'package:denuanime/features/main/presentation/common/dropdown_menu_filter.dart';
import 'package:denuanime/features/main/presentation/common/genre_item.dart';
import 'package:denuanime/features/main/presentation/common/recommendation_item.dart';
import 'package:denuanime/features/people/data/request/search_people_request.dart';
import 'package:denuanime/features/anime/domain/cubits/anime_cubit.dart';
import 'package:denuanime/features/anime/domain/cubits/anime_state.dart';
import 'package:denuanime/features/people/domain/repositories/people_repo.dart';
import 'package:denuanime/features/people/presentation/common/person_avatar_item_.dart';
import 'package:denuanime/features/people/domain/cubits/people_cubit.dart';
import 'package:denuanime/features/people/domain/cubits/people_state.dart';
import 'package:denuanime/features/people/presentation/person_details_view.dart';
import 'package:denuanime/features/people/presentation/search_person_view.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

enum RecentSegmentedButton { recent, ongoing, upcoming }

class _HomeViewState extends State<HomeView> {
  //? =========== variable
  int _selectedMenuIndex = 0;
  int currentCarouselIndex = 0;
  RecentSegmentedButton recentSegmentedButton = .recent;
  bool isFilterEnabled = true;
  int selectedType = 0;
  int selectedRating = 0;
  int selectedStatus = 0;
  int selectedOrder = 0;
  bool selectedSort = false; // false is asc, true is desc
  final CarouselController _carouselController = CarouselController();
  var filteredGenre = '';

  //for loading dialog (used in: signing out)
  Route<void>? _loadingRoute;

  //? ============ functions
  Future<void> _onSignOut() async {
    context.read<AuthCubit>().signOut();
  }

  void _onAddToFavorites(AnimeDetailsModel data, bool isFav) {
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

  void _onMenuSelection(int index) {
    //* close drawer
    Navigator.pop(context);
    setState(() {
      _selectedMenuIndex = index;
    });
  }

  void _onNavigateToAnimeDetails(int id) {
    Navigator.of(context).push(AnimeDetailsView.route(id));
  }

  void _onNavigateToPeopleDetails(int id) {
    Navigator.of(context).push(PersonDetailsView.route(id));
  }

  void _onNavigateToSearchPerson() {
    Navigator.of(context).push(
      MaterialPageRoute<SearchPersonView>(
        builder: (context) => BlocProvider(
          create: (_) => PeopleCubit(peopleRepo: context.read<PeopleRepo>())
            ..searchPeople(
              const SearchPeopleRequest(order_by: "favorites", sort: "desc"),
            ),
          child: const SearchPersonView(),
        ),
      ),
    );
  }

  void _onNavigateToSearchAnime() {
    Navigator.of(context).push(
      MaterialPageRoute<AnimeSearchView>(
        builder: (context) => BlocProvider(
          create: (context) => AnimeCubit(animeRepo: context.read<AnimeRepo>())
            ..searchAnime(
              const SearchAnimeRequest(
                order_by: "score",
                limit: "50",
                sort: "desc",
              ),
            ),
          child: const AnimeSearchView(),
        ),
      ),
    );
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

  String _toggleGenreSelection(int mal_id, bool selected) {
    return context.read<AnimeCubit>().toggleGenre(mal_id, selected);
  }

  void _searchAnime() {
    setState(() {
      currentCarouselIndex = 0;
    });
    if (_carouselController.hasClients) {
      _carouselController.jumpTo(0);
    }
    final type = DropdownMenuFilter.typeApiValues[selectedType];
    final rating = DropdownMenuFilter.ratingApiValues[selectedRating];
    final status = DropdownMenuFilter.statusApiValues[selectedStatus];
    final order = DropdownMenuFilter.orderApiValues[selectedOrder];

    context.read<AnimeCubit>().searchAnime(
      SearchAnimeRequest(
        type: type.isEmpty ? null : type,
        rating: rating.isEmpty ? null : rating,
        status: status.isEmpty ? null : status,
        genres: filteredGenre,
        order_by: order.isEmpty ? null : order,
        limit: "25",
        sort: selectedSort ? "desc" : "asc",
      ),
    );
  }

  Future<void> _loadPeople({bool refresh = false}) =>
      context.read<PeopleCubit>().searchPeople(
        const SearchPeopleRequest(
          order_by: "favorites",
          limit: "25",
          sort: "desc",
        ),
        refresh: refresh,
      );

  Future<void> _loadCarousel({bool refresh = false}) =>
      context.read<AnimeCubit>().searchAnime(
        const SearchAnimeRequest(
          type: "tv",
          order_by: "popularity",
          limit: "10",
          sort: "asc",
        ),
        refresh: refresh,
      );

  Future<void> _loadRecommendations({bool refresh = false}) =>
      context.read<AnimeCubit>().getAllRecommendations(
        const GetRecommendationsRequest(limit: "2", sfw: "true"),
        refresh: refresh,
      );

  Future<void> _loadRecents({bool refresh = false}) =>
      switch (recentSegmentedButton) {
        RecentSegmentedButton.recent =>
          context.read<AnimeCubit>().getLatestSchedules(refresh: refresh),
        RecentSegmentedButton.ongoing =>
          context.read<AnimeCubit>().getSeasonalAnimeCurrent(refresh: refresh),
        RecentSegmentedButton.upcoming =>
          context.read<AnimeCubit>().getSeasonalAnimeUpcoming(refresh: refresh),
      };

  // All at once: the Dio rate limiter (ApiClient) paces them under Tenrai's cap.
  Future<void> _loadAll({bool refresh = false}) => Future.wait([
    _loadPeople(refresh: refresh),
    context.read<AnimeCubit>().getAllGenres(refresh: refresh),
    _loadCarousel(refresh: refresh),
    _loadRecommendations(refresh: refresh),
    _loadRecents(refresh: refresh),
  ]);

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _carouselController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    //* gets users
    final user = context.select((AuthCubit cubit) => cubit.state.user);

    //* drawer
    final drawer = HomeDrawer(
      selected: _selectedMenuIndex,
      onSelect: _onMenuSelection,
      onSignOut: _onSignOut,
      name: user?.name ?? 'No display name',
      email: user?.email ?? "Email not found",
      photo: user?.photo,
    );

    //*============ changing of content for drawer
    return PopScope(
      // back from another drawer page returns to Home instead of closing the app
      canPop: _selectedMenuIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _selectedMenuIndex = 0);
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: switch (_selectedMenuIndex) {
          1 => AnimeFavoritesView(
            key: const ValueKey('favorites'),
            drawer: drawer,
          ),
          // 2 => RecentsView(key: const ValueKey('recents'), drawer: drawer),
          _ => Scaffold(
            //* ================= appbar
            appBar: AppBar(
              title: const Text("Home"),
              actions: [
                IconButton(
                  tooltip: 'Search',
                  onPressed: () {
                    _onNavigateToSearchAnime();
                  },
                  icon: const Icon(Icons.search),
                ),
                IconButton(
                  tooltip: 'Explore',
                  onPressed: () {
                    _onNavigateToExplore();
                  },
                  icon: const Icon(Icons.explore),
                ),
              ],
            ),
            //* =============== drawer
            drawer: drawer,

            //* ============== body
            body: BlocListener<AuthCubit, AuthState>(
              listenWhen: (previous, current) =>
                  previous.submission != current.submission,
              listener: (context, state) {
                if (state.submission is AsyncLoading) {
                  _loadingRoute = showLoadingDialog(
                    context,
                    message: 'Signing out...',
                  );
                } else {
                  final route = _loadingRoute;
                  if (route != null) {
                    hideLoadingDialog(route);
                    _loadingRoute = null;
                  }
                }
              },
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  //*--------------- Refresher
                  CupertinoSliverRefreshControl(
                    refreshTriggerPullDistance: 180,

                    onRefresh: () => _loadAll(refresh: true),
                  ),
                  //*-------------- People List
                  SliverToBoxAdapter(child: _TopPeopleSection(context)),
                  //* ---------------------- Filter
                  SliverToBoxAdapter(child: _FilterSection(context)),

                  //* ----------------- Carousel
                  SliverToBoxAdapter(child: _CarouselSection(context)),

                  //* -------------- Recommendation
                  SliverToBoxAdapter(child: _RecommendationSection(context)),

                  //* -------------------- Recents
                  SliverToBoxAdapter(child: _RecentHeaderSection(context)),
                  SliverPadding(
                    padding: const EdgeInsetsGeometry.symmetric(horizontal: 8),
                    sliver: BlocBuilder<AnimeCubit, AnimeState>(
                      buildWhen: (p, c) => p.recents != c.recents,
                      builder: (context, state) {
                        return switch (state.recents) {
                          AsyncIdle() ||
                          AsyncLoading() => const SliverToBoxAdapter(
                            child: HomeSchedulesItemSkeleton(),
                          ),

                          AsyncFailure(:final message) => SliverToBoxAdapter(
                            child: ErrorRetry(
                              message: message,
                              onRetry: _loadRecents,
                            ),
                          ),
                          AsyncData(:final value) when value.isEmpty =>
                            const SliverToBoxAdapter(
                              child: EmptyMessage(message: "Nothing here yet"),
                            ),
                          AsyncData(:final value) => SliverList.builder(
                            itemCount: value.length,
                            itemBuilder: (context, index) =>
                                AnimeHorizontalCardItem(
                                  onClickItem: () => _onNavigateToAnimeDetails(
                                    value[index].mal_id ?? -1,
                                  ),
                                  model: RecentEpisodesModel(
                                    entry: value[index],
                                    episodes: const [],
                                    region_locked: true,
                                  ),
                                ),
                          ),
                        };
                      },
                    ),
                  ),
                  //*===== END COLUMN
                ],
              ),
            ),
          ),
        },
      ),
    );
  }

  Widget _TopPeopleSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 8.0),
              child: Text(
                "TOP PEOPLE",
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
              ),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: () {
                _onNavigateToSearchPerson();
              },
              label: const Text("View all"),
              icon: const Icon(Icons.keyboard_arrow_right),
              iconAlignment: IconAlignment.end,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: const Size(
                  0,
                  0,
                ), // removes default min constraints
              ),
            ),
          ],
        ),

        BlocBuilder<PeopleCubit, PeopleState>(
          buildWhen: (p, c) => p.people != c.people,
          builder: (context, state) {
            // 80px avatar plus two lines of text that grow with font size.
            final stripHeight = 84 + MediaQuery.textScalerOf(context).scale(36);
            return switch (state.people) {
              AsyncIdle() || AsyncLoading() => SizedBox(
                height: stripHeight,
                child: const HomePeopleItemsSkeleton(isLoading: true),
              ),
              AsyncFailure(:final message) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: ErrorRetry(
                  message: message,
                  onRetry: _loadPeople,
                  compact: true,
                ),
              ),
              AsyncData(:final value) => SizedBox(
                height: stripHeight,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: value.length,
                  itemBuilder: (context, index) {
                    final person = value[index];

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          _onNavigateToPeopleDetails(person.mal_id ?? -1);
                        },
                        child: PersonItemView(people: person),
                      ),
                    );
                  },
                ),
              ),
            };
          },
        ),

        const Divider(thickness: 0.2),
      ],
    );
  }

  Widget _FilterSection(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            DropdownMenuFilter(
              enabled: isFilterEnabled,
              selectedType: selectedType,
              selectedRating: selectedRating,
              selectedStatus: selectedStatus,
              selectedOrder: selectedOrder,
              sortSwitch: selectedSort,
              onFilterChanged:
                  (typeIndex, ratingIndex, statusIndex, orderIndex) {
                    setState(() {
                      selectedType = typeIndex;
                      selectedRating = ratingIndex;
                      selectedStatus = statusIndex;
                      selectedOrder = orderIndex;
                      _searchAnime();
                    });
                  },
              onSwitch: (value) {
                setState(() {
                  selectedSort = value;
                  _searchAnime();
                });
              },
            ),
            // Text("Filter", style: TextStyle(color: primaryDark)),
            const SizedBox(width: 8),

            const SizedBox(
              height: 22,
              child: VerticalDivider(
                width: 1,
                thickness: 0.2,
                color: inversePrimary,
              ),
            ),
            const SizedBox(width: 8),

            Expanded(
              child: BlocBuilder<AnimeCubit, AnimeState>(
                buildWhen: (p, c) => p.genres != c.genres,
                builder: (context, state) {
                  return switch (state.genres) {
                    AsyncIdle() || AsyncLoading() =>
                      const HomeGenreItemsSkeleton(isLoading: true),
                    AsyncFailure(:final message) => ErrorRetry(
                      message: message,
                      onRetry: context.read<AnimeCubit>().getAllGenres,
                      compact: true,
                    ),
                    AsyncData(:final value) => SizedBox(
                      height: 40,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: value.length,
                        itemBuilder: (context, index) {
                          final genre = value[index];
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GenreItem(
                              size: GenreItemSize.small,
                              selectedBackgroundColor: primary,
                              onSelect: (v) {
                                filteredGenre = _toggleGenreSelection(
                                  genre.mal_id!,
                                  v,
                                );
                                _searchAnime();
                              },
                              genre: genre,
                            ),
                          );
                        },
                      ),
                    ),
                  };
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _CarouselSection(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          height: (MediaQuery.sizeOf(context).height * 0.65).clamp(420, 600),
          color: background,

          child: BlocBuilder<AnimeCubit, AnimeState>(
            buildWhen: (p, c) => p.animes != c.animes,
            builder: (context, state) {
              return switch (state.animes) {
                AsyncIdle() || AsyncLoading() =>
                  const HomeCarouselItemsSkeleton(isLoading: true),
                AsyncFailure(:final message) => ErrorRetry(
                  message: message,
                  onRetry: _searchAnime,
                ),

                AsyncData(:final value) when value.isEmpty =>
                  const EmptyMessage(message: "No animes found"),
                AsyncData(:final value) => CarouselView.weighted(
                  controller: _carouselController,
                  enableSplash: false,
                  backgroundColor: background,
                  itemSnapping: true,
                  flexWeights: const [6, 1],
                  shape: const RoundedRectangleBorder(),
                  scrollDirection: Axis.horizontal,
                  onIndexChanged: (index) {
                    setState(() => currentCarouselIndex = index);
                  },
                  children: List<Widget>.generate(
                    value.length,
                    (index) => AnimeCarouselItem(
                      animeDetails: value[index],
                      shouldShowDetails: index == currentCarouselIndex,
                      onTap: () =>
                          _onNavigateToAnimeDetails(value[index].mal_id ?? -1),
                      onFavorites: (isFav) {
                        _onAddToFavorites(value[index], isFav);
                      },
                    ),
                  ),
                ),
              };
            },
          ),
        ),
      ],
    );
  }

  Widget _RecommendationSection(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 16),

        Padding(
          padding: const EdgeInsetsGeometry.symmetric(horizontal: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Recommendations",
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: white),
                  ),
                  Text(
                    "You might be interested in",
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),

              const Spacer(),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                ),
                onPressed: () {
                  _onNavigateToExplore();
                },
                child: const Text("Explore"),
              ),
            ],
          ),
        ),

        BlocBuilder<AnimeCubit, AnimeState>(
          buildWhen: (p, c) => p.recommendations != c.recommendations,
          builder: (context, state) {
            return switch (state.recommendations) {
              AsyncIdle() || AsyncLoading() =>
                const HomeRecommendationItemsSkeleton(isLoading: true),

              AsyncFailure(:final message) => ErrorRetry(
                message: message,
                onRetry: _loadRecommendations,
              ),

              AsyncData(:final value) => Column(
                children: List.generate(
                  value.length,
                  (index) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: RecommendationItem(
                      recommendationModel: value[index],
                      onLearnMore: _onNavigateToAnimeDetails,
                    ),
                  ),
                ),
              ),
            };
          },
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _RecentHeaderSection(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 16),
          child: BlocBuilder<AnimeCubit, AnimeState>(
            buildWhen: (p, c) => p.recents != c.recents,
            builder: (context, state) {
              return SegmentedButton<RecentSegmentedButton>(
                // the checkmark made the selected segment, and the whole control, change width
                showSelectedIcon: false,
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith<Color?>((
                    states,
                  ) {
                    if (states.contains(WidgetState.disabled)) {
                      return Colors.transparent;
                    }
                    if (states.contains(WidgetState.selected)) {
                      return primary;
                    }
                    return Colors.transparent;
                  }),
                ),

                segments: const <ButtonSegment<RecentSegmentedButton>>[
                  ButtonSegment<RecentSegmentedButton>(
                    value: RecentSegmentedButton.recent,
                    label: Text("Recent"),
                  ),
                  ButtonSegment<RecentSegmentedButton>(
                    value: RecentSegmentedButton.ongoing,
                    label: Text("Ongoing"),
                  ),
                  ButtonSegment<RecentSegmentedButton>(
                    value: RecentSegmentedButton.upcoming,
                    label: Text("Upcoming"),
                  ),
                ],
                selected: {recentSegmentedButton},
                // stays enabled while loading: the cubit keeps only the
                // latest tab's answer, and repeats come from the cache
                onSelectionChanged: (Set<RecentSegmentedButton> newSelection) {
                  final next = newSelection.first;
                  if (next == recentSegmentedButton) return;

                  setState(() => recentSegmentedButton = next);
                  _loadRecents();
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
