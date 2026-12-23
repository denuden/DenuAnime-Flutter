import 'dart:async';

import 'package:denuanime/features/common/presentation/error_retry.dart';
import 'package:denuanime/features/common/presentation/skeleton/search_people_card_items_skeleton.dart';
import 'package:denuanime/features/people/data/request/search_people_request.dart';
import 'package:denuanime/features/people/domain/cubits/people_cubit.dart';
import 'package:denuanime/features/people/domain/cubits/people_state.dart';
import 'package:denuanime/features/people/domain/entities/people_model.dart';
import 'package:denuanime/features/people/presentation/common/person_card_search_item.dart';
import 'package:denuanime/features/people/presentation/person_details_view.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:flutter/cupertino.dart';
import 'package:denuanime/features/common/presentation/refresh_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SearchPersonView extends StatefulWidget {
  const SearchPersonView({super.key});

  @override
  State<SearchPersonView> createState() => _SearchPersonViewState();
}

class _SearchPersonViewState extends State<SearchPersonView> {
  final SearchController searchController = SearchController();

  Timer? _searchTimer;
  final List<String> _previousSearches = [];
  static const _defaultRequest = SearchPeopleRequest(
    order_by: "favorites",
    sort: "desc",
  );
  // what is on screen now, so pull-to-refresh repeats the latest search
  SearchPeopleRequest _lastRequest = _defaultRequest;

  //?========= functions
  void _searchPeople(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    _lastRequest = SearchPeopleRequest(
      q: trimmed,
      order_by: "favorites",
      sort: "desc",
      limit: "50",
    );
    context.read<PeopleCubit>().searchPeople(_lastRequest);

    setState(() {
      _previousSearches.remove(trimmed);
      _previousSearches.insert(0, trimmed);
    });
  }

  void _clearSearch() {
    _searchTimer?.cancel();
    setState(() => _lastRequest = _defaultRequest);
    context.read<PeopleCubit>().searchPeople(_lastRequest);
  }

  void _onSearchChanged() {
    _searchTimer?.cancel();

    if (searchController.text.trim().isEmpty) {
      return;
    }

    _searchTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      _searchPeople(searchController.text);
    });
  }

  void _onNavigateToPeopleDetails(int id) {
    Navigator.of(context).push(PersonDetailsView.route(id));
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

  //?========= widget
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Search People"),
        actions: [
          SearchAnchor(
            viewHintText: "Search people...",
            searchController: searchController,
            // full screen: the anchored popup left uncovered strips around it
            isFullScreen: true,
            textInputAction: TextInputAction.done,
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
                  _searchPeople(searchController.text);
                  searchController.closeView(searchController.text);
                  searchController.clear();
                },
                icon: const Icon(Icons.search),
              ),
            ],
            viewOnSubmitted: (value) {
              _searchPeople(value);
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
                      _searchPeople(typed);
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
                    title: Text("Type a name and press search"),
                    subtitle: Text("Your recent searches will show here"),
                  ),
                ];
              }
              return _previousSearches.map((query) {
                return ListTile(
                  leading: const Icon(Icons.history),
                  title: Text(query),
                  onTap: () {
                    _searchPeople(query);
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
            //* active search, tap x to go back to the top people list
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
            Expanded(
              child: BlocBuilder<PeopleCubit, PeopleState>(
                buildWhen: (p, c) => p.people != c.people,
                builder: (context, state) {
                  return switch (state.people) {
                    AsyncIdle() || AsyncLoading() => _buildSkeleton(),
                    AsyncFailure(:final message) => ErrorRetry(
                      message: message,
                      onRetry: () => context.read<PeopleCubit>().searchPeople(
                        _lastRequest,
                      ),
                    ),
                    AsyncData(:final value) => _buildResults(value),
                  };
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkeleton() {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 5,
      itemBuilder: (context, index) => const SearchPeopleCardItemsSkeleton(),
    );
  }

  Widget _buildResults(List<PeopleModel> people) {
    if (people.isEmpty) {
      return const EmptyMessage(message: "No person found");
    }

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        CupertinoSliverRefreshControl(
          refreshTriggerPullDistance: 180,

          onRefresh: () => refreshWithMessage(context, [
            context.read<PeopleCubit>().searchPeople(
              _lastRequest,
              refresh: true,
            ),
          ]),
        ),
        SliverList.builder(
          itemCount: people.length,
          itemBuilder: (context, index) {
            final person = people[index];

            return PersonCardSearchItem(
              peopleModel: person,
              onClick: () {
                _onNavigateToPeopleDetails(person.mal_id ?? -1);
              },
            );
          },
        ),
        // keeps the last row off the home indicator
        SliverToBoxAdapter(
          child: SizedBox(height: MediaQuery.paddingOf(context).bottom),
        ),
      ],
    );
  }
}
