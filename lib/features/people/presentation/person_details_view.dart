import 'dart:ui';

import 'package:denuanime/features/anime/presentation/anime_character_details_view.dart';
import 'package:denuanime/features/common/entities/image_type_model.dart';
import 'package:denuanime/features/common/presentation/custom_image_network.dart';
import 'package:denuanime/features/common/presentation/error_retry.dart';
import 'package:denuanime/features/common/presentation/skeleton/person_details_view_skeleton.dart';
import 'package:denuanime/features/people/domain/cubits/people_cubit.dart';
import 'package:denuanime/features/people/domain/cubits/people_state.dart';
import 'package:denuanime/features/people/domain/entities/people_model.dart';
import 'package:denuanime/features/people/domain/repositories/people_repo.dart';
import 'package:denuanime/features/people/presentation/common/person_character_item.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/app_web_view.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:denuanime/utils/datetime_formatter.dart';
import 'package:denuanime/utils/reveal_section.dart';
import 'package:flutter/cupertino.dart';
import 'package:denuanime/features/common/presentation/refresh_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

class PersonDetailsView extends StatefulWidget {
  final int id;
  const PersonDetailsView({super.key, required this.id});

  /// Every navigation to this page goes through here,
  /// so each person page gets its own cubit.
  static Route<void> route(int id) {
    return MaterialPageRoute<void>(
      builder: (context) {
        return BlocProvider(
          create: (context) {
            return PeopleCubit(peopleRepo: context.read<PeopleRepo>());
          },
          child: PersonDetailsView(id: id),
        );
      },
    );
  }

  @override
  State<PersonDetailsView> createState() => _PersonDetailsViewState();
}

class _PersonDetailsViewState extends State<PersonDetailsView> {
  final PageController _pageController = PageController();
  final ScrollController _controller = ScrollController();

  int _currentPage = 0;
  bool _expanded = false;
  final GlobalKey _sectionKey = GlobalKey();

  bool _showFab = false;

  //?========= functions
  @override
  void initState() {
    //call full details people
    context.read<PeopleCubit>().getFullPeopleDetails(widget.id);

    //* jump back to top
    _controller.addListener(() {
      final show = _controller.offset > 1000; // adjust threshold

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
    _pageController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _navigateToCharacterDetails(int id, String role) {
    Navigator.of(
      context,
    ).push(AnimeCharacterDetailsView.route(id: id, role: role));
  }

  void _animateToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 300),
      curve: Curves.ease,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("VA Details")),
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
      body: SafeArea(
        // landscape: keep content clear of the display cutout and side bars
        top: false,
        bottom: false,
        child: BlocBuilder<PeopleCubit, PeopleState>(
          builder: (context, state) {
            return switch (state.personDetails) {
              AsyncIdle() ||
              AsyncLoading() => const PersonDetailsViewSkeleton(),
              AsyncFailure(:final message) => ErrorRetry(
                message: message,
                onRetry: () =>
                    context.read<PeopleCubit>().getFullPeopleDetails(widget.id),
              ),
              AsyncData(:final value) => _buildContent(context, value),
            };
          },
        ),
      ),
    );
  }

  //?========= main content
  Widget _buildContent(BuildContext context, PeopleModel person) {
    final alternateNames = person.alternate_names ?? [];
    final voices = person.voices ?? [];

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      controller: _controller,
      slivers: [
        //* Refresh
        CupertinoSliverRefreshControl(
          refreshTriggerPullDistance: 180,
          onRefresh: () => refreshWithMessage(context, [
            //call full details people
            context.read<PeopleCubit>().getFullPeopleDetails(
              widget.id,
              refresh: true,
            ),
          ]),
        ),

        //* Header
        SliverToBoxAdapter(child: _PicturesHeader(context)),

        //* Body
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),

                Wrap(
                  spacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    Text(
                      person.name ?? 'Unknown Name',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      "(${person.given_name ?? '--'} ${person.family_name ?? '--'})",
                    ),
                  ],
                ),
                Text(
                  "Alternate name: ${alternateNames.isEmpty ? "N/A" : alternateNames.join(", ")}",
                ),

                const SizedBox(height: 16),

                //* birthday
                Row(
                  children: [
                    const Icon(Icons.calendar_month, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        DateTimeFormatter.formatFromIso(
                          person.birthday ?? '',
                          "MMMM dd, yyyy",
                        ),
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: inversePrimary),
                      ),
                    ),
                  ],
                ),

                //* favorites
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.favorite, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        NumberFormat.decimalPattern().format(
                          person.favorites ?? 0,
                        ),
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: inversePrimary),
                      ),
                    ),
                  ],
                ),

                //* link
                InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  onTap: (person.url ?? '').isEmpty
                      ? null
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute<AppWebView>(
                            builder: (_) => AppWebView(url: person.url!),
                          ),
                        ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.link, size: 20, color: primaryLight),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            person.url ?? '---',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: primaryLight,
                                  decoration: TextDecoration.underline,
                                  decorationColor: primaryLight,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                //* about
                const SizedBox(height: 12),
                AnimatedSize(
                  key: _sectionKey,
                  alignment: Alignment.topLeft,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  child: Text(
                    person.about ?? 'Nondescript',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: white, height: 1.5),
                    maxLines: _expanded ? null : 10,
                    overflow: _expanded
                        ? TextOverflow.visible
                        : TextOverflow.ellipsis,
                  ),
                ),

                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      if (_expanded) {
                        revealSectionTop(_sectionKey);
                      }
                      setState(() {
                        _expanded = !_expanded;
                      });
                    },
                    child: Text(
                      _expanded ? "Hide" : "See more",
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ], // * end column
            ),
          ),
        ),

        //* ====== VOICES
        SliverToBoxAdapter(
          child: Column(
            children: [
              const SizedBox(height: 16),
              Text("Voices", style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
            ],
          ),
        ),

        if (voices.isEmpty)
          const SliverToBoxAdapter(
            child: Center(child: Text("This person didn't voice any anime")),
          )
        else
          SliverList.builder(
            itemCount: voices.length,
            itemBuilder: (context, index) {
              final voice = voices[index];

              return PersonCharacterItem(
                voicesModel: voice,
                onClick: () {
                  _navigateToCharacterDetails(
                    voice.character?.mal_id ?? -1,
                    voice.role ?? '---',
                  );
                },
              );
            },
          ),

        // room under the last row so the back-to-top button doesn't cover it
        SliverToBoxAdapter(
          child: SizedBox(height: 88 + MediaQuery.paddingOf(context).bottom),
        ),
      ], //* end
    );
  }

  //?========= pictures header
  Widget _PicturesHeader(BuildContext context) {
    return BlocBuilder<PeopleCubit, PeopleState>(
      buildWhen: (p, c) => p.pictures != c.pictures,
      builder: (context, state) {
        return switch (state.pictures) {
          AsyncIdle() || AsyncFailure() => const SizedBox.shrink(),
          AsyncLoading() => const SizedBox(
            height: 200,
            child: ColoredBox(color: secondary),
          ),
          AsyncData(:final value) =>
            value.isEmpty ? const SizedBox.shrink() : _buildGallery(value),
        };
      },
    );
  }

  Widget _buildGallery(List<ImageTypeModel> pictures) {
    return SizedBox(
      height: 200,
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() {
                _currentPage = index;
              });
            },
            itemCount: pictures.length,
            itemBuilder: (context, index) {
              final url = pictures[index].jpg?.image_url ?? '';

              return Stack(
                children: [
                  ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                    child: CustomImageNetwork(
                      url,
                      height: 200,
                      boxFit: BoxFit.cover,
                    ),
                  ),
                  Container(color: Colors.black.withValues(alpha: 0.25)),
                  CustomImageNetwork(
                    url,
                    height: 200,
                    boxFit: BoxFit.fitHeight,
                  ),
                ], //*end image stack
              );
            },
          ),

          if (pictures.length > 1) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: 'Previous picture',
                style: ButtonStyle(
                  backgroundColor: WidgetStatePropertyAll(
                    secondary.withValues(alpha: 0.4),
                  ),
                ),
                onPressed: () {
                  if (_currentPage > 0) {
                    _animateToPage(_currentPage - 1);
                  }
                },
                icon: const Icon(Icons.keyboard_arrow_left),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: 'Next picture',
                style: ButtonStyle(
                  backgroundColor: WidgetStatePropertyAll(
                    secondary.withValues(alpha: 0.4),
                  ),
                ),
                onPressed: () {
                  if (_currentPage < pictures.length - 1) {
                    _animateToPage(_currentPage + 1);
                  }
                },
                icon: const Icon(Icons.keyboard_arrow_right),
              ),
            ),
            Positioned(
              bottom: 8,
              left: 0,
              right: 0,
              child: Wrap(
                alignment: WrapAlignment.center,
                runSpacing: 4,
                children: List.generate(pictures.length, (index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Icon(
                      Icons.circle,
                      size: 10,
                      color: index == _currentPage ? primary : textSecondary,
                    ),
                  );
                }),
              ),
            ),
          ],
        ], //*end stack
      ),
    );
  }
}
