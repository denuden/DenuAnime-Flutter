import 'dart:async';

import 'package:denuanime/features/anime/domain/cubits/anime_cubit.dart';
import 'package:denuanime/features/anime/domain/cubits/recents_cubit.dart';
import 'package:denuanime/features/anime/domain/cubits/recents_state.dart';
import 'package:denuanime/features/anime/domain/entities/recent_anime_model.dart';
import 'package:denuanime/features/anime/domain/repositories/anime_repo.dart';
import 'package:denuanime/features/anime/presentation/anime_details_view.dart';
import 'package:denuanime/features/anime/presentation/anime_explore_view.dart';
import 'package:denuanime/features/anime/presentation/common/anime_grid_item.dart';
import 'package:denuanime/features/anime/presentation/common/recents_grid_item.dart';
import 'package:denuanime/features/anime/presentation/common/recents_list_item.dart';
import 'package:denuanime/features/anime/presentation/common/screen_view_toggle.dart';
import 'package:denuanime/features/anime/presentation/common/synced_list_header.dart';
import 'package:denuanime/features/auth/domain/cubits/auth_cubit.dart';
import 'package:denuanime/features/auth/presentation/common/sign_in_message.dart';
import 'package:denuanime/features/common/presentation/error_retry.dart';
import 'package:denuanime/features/common/presentation/icon_message.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RecentsView extends StatefulWidget {
  final VoidCallback onOpenMenu;

  const RecentsView({super.key, required this.onOpenMenu});

  @override
  State<RecentsView> createState() => _RecentsViewState();
}

class _RecentsViewState extends State<RecentsView> {
  //? =========== Variables
  ScreenView _screenView = .grid;
  late final Timer _labelTimer;

  //? ============= function
  @override
  void initState() {
    super.initState();
    if (context.read<AuthCubit>().state.user != null) {
      context.read<RecentsCubit>().start();
    }
    // keeps "Just now" and "25 min ago" right while the page stays alive
    _labelTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _labelTimer.cancel();
    super.dispose();
  }

  void _onNavigateToAnimeDetails(int id) {
    Navigator.of(context).push(AnimeDetailsView.route(id));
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

  // Only a scroll towards the end loads more. Switching to the shorter list
  // can make Flutter scroll back up by itself, and that must not read anything.
  // Neither must the bounce back at the top after pull-to-refresh.
  bool _onScroll(ScrollUpdateNotification notification) {
    final metrics = notification.metrics;
    if ((notification.scrollDelta ?? 0) > 0 &&
        metrics.pixels > metrics.minScrollExtent &&
        metrics.extentAfter < 400) {
      _loadMore();
    }
    return false;
  }

  // after a failure only the Retry button loads again
  void _loadMore() {
    final cubit = context.read<RecentsCubit>();
    if (!cubit.state.didLoadMoreFail) cubit.loadMore();
  }

  // On a large tablet one page may not fill the screen, and then there is
  // nothing to scroll. Runs on new data only, so switching views reads nothing.
  void _fillScreen(BuildContext context, RecentsState state) {
    if (!state.hasNextPage) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final positions = PrimaryScrollController.of(this.context).positions;
      if (positions.length == 1 && positions.single.maxScrollExtent <= 0) {
        _loadMore();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isGuest = context.select((AuthCubit c) => c.state.user == null);

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        leading: DrawerButton(onPressed: widget.onOpenMenu),
        // shrinks beside the switch on small phones and with large text
        title: const FittedBox(fit: BoxFit.scaleDown, child: Text("Recents")),
        actions: [
          if (!isGuest)
            ScreenViewToggle(
              selected: _screenView,
              onChanged: (view) => setState(() => _screenView = view),
            ),
          // keeps the toggle off the right screen edge
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: BlocConsumer<RecentsCubit, RecentsState>(
          listenWhen: (previous, current) =>
              previous.recents != current.recents,
          listener: _fillScreen,
          builder: (context, state) {
            if (isGuest) {
              return const SignInMessage(
                icon: Icons.history,
                message: "Sign in to keep a history of the anime you open.",
              );
            }
            return switch (state.recents) {
              AsyncIdle() || AsyncLoading() => Center(
                child: state.isSyncing
                    ? const _SyncProgress()
                    : const CircularProgressIndicator(),
              ),
              AsyncFailure(:final message) => ErrorRetry(
                message: message,
                onRetry: context.read<RecentsCubit>().start,
              ),
              AsyncData(:final value) when value.isEmpty => _buildEmpty(),
              AsyncData(:final value) => _buildRecents(value, state),
            };
          },
        ),
      ),
    );
  }

  Widget _buildRecents(List<RecentAnimeModel> recents, RecentsState state) {
    return Column(
      children: [
        //*Header
        Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: SyncedListHeader(
            label: "Last visited first",
            isSyncing: state.isSyncing,
          ),
        ),

        //* list
        Expanded(
          child: NotificationListener<ScrollUpdateNotification>(
            onNotification: _onScroll,
            child: CustomScrollView(
              // bouncing is what makes pull-to-refresh work, also on Android
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                // the list is already live, so this is only the animation
                CupertinoSliverRefreshControl(
                  refreshTriggerPullDistance: 180,
                  onRefresh: () =>
                      Future<void>.delayed(const Duration(milliseconds: 700)),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  sliver: switch (_screenView) {
                    ScreenView.grid => SliverGrid.builder(
                      gridDelegate: animeGridDelegate,
                      itemCount: recents.length,
                      itemBuilder: (context, index) => RecentsGridItem(
                        anime: recents[index],
                        onTap: () =>
                            _onNavigateToAnimeDetails(recents[index].mal_id),
                      ),
                    ),
                    ScreenView.list => SliverList.separated(
                      itemCount: recents.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) => RecentsListItem(
                        anime: recents[index],
                        onTap: () =>
                            _onNavigateToAnimeDetails(recents[index].mal_id),
                      ),
                    ),
                  },
                ),
                SliverToBoxAdapter(child: _buildFooter(state)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(RecentsState state) {
    return Padding(
      // extra bottom room keeps it off the home indicator
      padding: EdgeInsets.only(
        top: AppSpacing.md,
        bottom: AppSpacing.md + MediaQuery.paddingOf(context).bottom,
      ),
      child: state.isSyncing
          ? const _SyncProgress()
          : state.isLoadingMore
          ? const _Progress("Loading more")
          : state.didLoadMoreFail
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: ErrorRetry(
                message: '',
                compact: true,
                onRetry: context.read<RecentsCubit>().loadMore,
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  Widget _buildEmpty() {
    return IconMessage(
      icon: Icons.history,
      title: "No recents yet",
      message:
          "Open any anime and it will show up here. Your history syncs to your account.",
      actionIcon: Icons.explore,
      actionLabel: "Explore Anime",
      onAction: _onNavigateToExplore,
    );
  }
}

class _Progress extends StatelessWidget {
  final String label;

  const _Progress(this.label);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}

/// Offline, the server never answers and no error comes, so after a few
/// seconds this says why it's still waiting.
class _SyncProgress extends StatefulWidget {
  const _SyncProgress();

  @override
  State<_SyncProgress> createState() => _SyncProgressState();
}

class _SyncProgressState extends State<_SyncProgress> {
  late final Timer _slowTimer;
  bool _isSlow = false;

  @override
  void initState() {
    super.initState();
    _slowTimer = Timer(
      const Duration(seconds: 5),
      () => setState(() => _isSlow = true),
    );
  }

  @override
  void dispose() {
    _slowTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _Progress("Syncing your history"),
          if (_isSlow) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              "This is taking a while. Check your internet connection.",
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
