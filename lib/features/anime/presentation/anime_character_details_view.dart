import 'dart:math';

import 'package:denuanime/features/character/domain/cubits/character_cubit.dart';
import 'package:denuanime/features/character/domain/cubits/character_state.dart';
import 'package:denuanime/features/character/domain/entities/character_full_model.dart';
import 'package:denuanime/features/character/domain/repositories/character_repo.dart';
import 'package:denuanime/features/common/presentation/custom_image_network.dart';
import 'package:denuanime/features/common/presentation/error_retry.dart';
import 'package:denuanime/features/common/presentation/error_with_back_button.dart';
import 'package:denuanime/features/common/presentation/skeleton/about_voice_actor_skeleton.dart';
import 'package:denuanime/features/common/presentation/skeleton/character_details_view_skeleton.dart';
import 'package:denuanime/features/common/presentation/spoiler_text.dart';
import 'package:denuanime/features/people/domain/entities/people_model.dart';
import 'package:denuanime/features/people/domain/repositories/people_repo.dart';
import 'package:denuanime/features/people/presentation/common/person_card_language_item.dart';
import 'package:denuanime/features/people/presentation/person_details_view.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/app_web_view.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:denuanime/utils/datetime_formatter.dart';
import 'package:denuanime/utils/truncate_text.dart';
import 'package:denuanime/utils/reveal_section.dart';
import 'package:flutter/cupertino.dart';
import 'package:denuanime/features/common/presentation/refresh_snackbar.dart';
import 'package:denuanime/features/common/presentation/header_titles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

class AnimeCharacterDetailsView extends StatefulWidget {
  final int id;
  final String role;
  const AnimeCharacterDetailsView({
    super.key,
    required this.id,
    required this.role,
  });

  static Route<void> route({required int id, required String role}) {
    return MaterialPageRoute<void>(
      builder: (context) {
        return BlocProvider(
          create: (context) {
            return CharacterCubit(
              characterRepo: context.read<CharacterRepo>(),
              peopleRepo: context.read<PeopleRepo>(),
            );
          },
          child: AnimeCharacterDetailsView(id: id, role: role),
        );
      },
    );
  }

  @override
  State<AnimeCharacterDetailsView> createState() =>
      _AnimeCharacterDetailsViewState();
}

class _AnimeCharacterDetailsViewState extends State<AnimeCharacterDetailsView> {
  bool _expanded = false;
  final GlobalKey _sectionKey = GlobalKey();

  //for detecting spoiler tag
  final regex = RegExp(r'\[Spoiler\](.*?)\[/Spoiler\]', dotAll: true);

  // leaves room for the content in landscape
  double get _headerHeight => min(500, MediaQuery.sizeOf(context).height * 0.7);

  //? ========== functions
  void _onNavigateToPersonDetails(int id) {
    Navigator.of(context).push(PersonDetailsView.route(id));
  }

  void _onOpenWebProfile(String url) {
    Navigator.push(
      context,
      MaterialPageRoute<AppWebView>(
        builder: (_) {
          return AppWebView(url: url);
        },
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    //get character details full
    context.read<CharacterCubit>().loadCharacter(widget.id);
  }

  //*? ============ widget
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: BlocBuilder<CharacterCubit, CharacterState>(
        buildWhen: (p, c) => p.character != c.character,
        builder: (context, state) {
          return switch (state.character) {
            AsyncIdle() || AsyncLoading() => CharacterDetailsViewSkeleton(
              headerHeight: _headerHeight,
            ),
            AsyncFailure(:final message) => ErrorWithBackButton(
              child: ErrorRetry(
                message: message,
                onRetry: () =>
                    context.read<CharacterCubit>().loadCharacter(widget.id),
              ),
            ),
            AsyncData(:final value) => _buildContent(context, value),
          };
        },
      ),
    );
  }

  //? ================== main content
  Widget _buildContent(BuildContext context, CharacterFullModel character) {
    final about = character.about ?? "No about available.";

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        //* ====== appbar
        SliverAppBar(
          expandedHeight: _headerHeight,
          pinned: true,
          backgroundColor: background,

          leading: const BackButton(
            style: ButtonStyle(
              backgroundColor: WidgetStatePropertyAll(Colors.black38),
            ),
          ),

          //* ========== app bar titles and desc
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
                  // Background image
                  CustomImageNetwork(
                    character.images?.jpg?.image_url ?? '',
                    height: double.maxFinite,
                  ),
                  // Dark gradient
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

                  //* Character name
                  if (isExpanded)
                    HeaderTitles(
                      expandedHeight: _headerHeight,
                      collapse: collapse,
                      children: [
                        Text(
                          character.name ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(
                            context,
                          ).textTheme.titleLarge?.copyWith(color: white),
                        ),
                        Text(
                          character.name_kanji ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(
                            context,
                          ).textTheme.titleSmall?.copyWith(color: white),
                        ),
                        Text(
                          widget.role,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ],
                    ),

                  //* Collapsed title
                  if (!isExpanded)
                    Positioned(
                      left: 56 + MediaQuery.paddingOf(context).left,
                      right: 56 + MediaQuery.paddingOf(context).right,
                      bottom: 12,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        // the bar's height is fixed, so its text is capped like
                        // AppBar's own title
                        child: MediaQuery.withClampedTextScaling(
                          maxScaleFactor: 1.34,
                          child: Text(
                            character.name ?? '',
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

        //* ====== refresh
        CupertinoSliverRefreshControl(
          refreshTriggerPullDistance: 180,
          onRefresh: () => refreshWithMessage(context, [
            context.read<CharacterCubit>().loadCharacter(
              widget.id,
              refresh: true,
            ),
          ]),
        ),

        // landscape: content slivers stay clear of the cutout; the header stays full-bleed
        SliverSafeArea(
          top: false,
          bottom: false,
          sliver: SliverMainAxisGroup(
            slivers: [
              //* ========== main body
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      //* About
                      Text("About", key: _sectionKey),
                      const SizedBox(height: 12),
                      Text(
                        "Nicknames: ${(character.nicknames?.isNotEmpty ?? false) ? character.nicknames!.join(", ") : '---'}",
                      ),
                      AnimatedSize(
                        alignment: Alignment.topLeft,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        child: SpoilerText(
                          text: _expanded ? about : truncateAbout(about, 400),
                          style: Theme.of(
                            context,
                          ).textTheme.bodyMedium?.copyWith(height: 1.5),
                        ),
                      ),

                      if (about.length > 400)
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
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),

                      //*voice actors
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Container(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: secondary,
                            ),
                            child: const Padding(
                              padding: EdgeInsets.all(8),
                              child: Icon(
                                Icons.mic_none_outlined,
                                color: primaryGlow,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "Voice Actors",
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: white,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                        ],
                      ),

                      //? ----- voice actor list
                      _VoiceActorSection(context),

                      // clear of Android's 3-button bar
                      SizedBox(
                        height: 32 + MediaQuery.paddingOf(context).bottom,
                      ),
                    ], //*end
                  ),
                ),
              ),
            ],
          ),
        ),
      ], //?end slivers
    );
  }

  //? ================== voice actors
  Widget _VoiceActorSection(BuildContext context) {
    return BlocBuilder<CharacterCubit, CharacterState>(
      buildWhen: (p, c) {
        return p.character != c.character ||
            p.selectedVoiceActor != c.selectedVoiceActor ||
            p.selectedVoiceIndex != c.selectedVoiceIndex;
      },
      builder: (context, state) {
        final character = state.character;

        if (character is! AsyncData<CharacterFullModel>) {
          return const SizedBox.shrink();
        }

        final voices = character.value.voices ?? [];

        return Column(
          children: [
            if (voices.isEmpty)
              const Text("No voice actor/actress found.")
            else
              SizedBox(
                height: PersonCardLanguageItem.heightOf(context),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: voices.length,
                  itemBuilder: (context, index) {
                    return SizedBox(
                      width: 300,
                      child: PersonCardLanguageItem(
                        voiceActorModel: voices[index],
                        isSelected: state.selectedVoiceIndex == index,
                        onSelect: () {
                          context.read<CharacterCubit>().selectVoiceActor(
                            index,
                          );
                        },
                        onClickWebProfile: (url) {
                          _onOpenWebProfile(url);
                        },
                      ),
                    );
                  },
                ),
              ),

            const SizedBox(height: 4),

            switch (state.selectedVoiceActor) {
              AsyncIdle() => const SizedBox.shrink(),
              AsyncLoading() => const AboutVoiceActorSkeleton(),
              AsyncFailure(:final message) => ErrorRetry(
                message: message,
                onRetry: () => context.read<CharacterCubit>().selectVoiceActor(
                  state.selectedVoiceIndex,
                ),
              ),
              AsyncData(:final value) => _AboutVoiceActor(value),
            },
          ],
        );
      },
    );
  }

  //? ================== about voice actor card
  Widget _AboutVoiceActor(PeopleModel peopleModel) {
    return Card.outlined(
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: textHint),
        borderRadius: BorderRadius.circular(20),
      ),
      color: secondary,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.info_outline, color: primaryGlow),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "About the Voice Actor/Actress",
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: inversePrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    "Birthdate: ${DateTimeFormatter.formatFromIso(peopleModel.birthday ?? "---", "MMM dd, yyyy")}\nFavorites: ${NumberFormat("#,###").format(peopleModel.favorites ?? 0)}",
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: white, height: 1.5),
                    maxLines: 6,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    //GO to person page
                    _onNavigateToPersonDetails(peopleModel.mal_id ?? -1);
                  },
                  child: Text(
                    "See more",
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
