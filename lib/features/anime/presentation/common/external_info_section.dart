import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/anime/domain/entities/entry_model.dart';
import 'package:denuanime/features/anime/presentation/anime_details_view.dart';
import 'package:denuanime/features/anime/presentation/common/external_link_labels.dart';
import 'package:denuanime/features/common/presentation/custom_image_network.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

/* *
* USED IN; 
*  anime details view -> The other details 
*/
class ExternalInfoSection extends StatelessWidget {
  final AnimeDetailsModel data;
  final void Function(String) onTap;

  const ExternalInfoSection({
    super.key,
    required this.data,
    required this.onTap,
  });

  // Manga and anime ids overlap, so only an anime may open the details page.
  void _openEntry(BuildContext context, EntryModel entry) {
    final id = entry.mal_id;
    if (entry.type == 'anime' && id != null) {
      Navigator.of(context).push(AnimeDetailsView.route(id));
    } else if (entry.url case final url? when url.isNotEmpty) {
      onTap(url);
    }
  }

  @override
  Widget build(BuildContext context) {
    final externalLabels = externalLinkLabels(data.external ?? const []);
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          //*======= STUDIOS
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SvgPicture.asset(
                    "assets/icons/ic_camera.svg",
                    colorFilter: const ColorFilter.mode(
                      primary,
                      BlendMode.srcIn,
                    ),
                    height: 24,
                    width: 24,
                  ),
                  const SizedBox(width: 16),
                  const Expanded(child: _SectionTitle("STUDIOS")),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                direction: Axis.horizontal,
                children: List.generate(data.studios?.length ?? 0, (index) {
                  return ActionChip(
                    onPressed: (data.studios![index].url ?? '').isEmpty
                        ? null
                        : () => onTap(data.studios![index].url!),
                    label: Text(data.studios![index].name ?? "---"),
                    color: const WidgetStatePropertyAll(tertiary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadiusGeometry.circular(8),
                      side: const BorderSide(color: primary, width: 1),
                    ),
                  );
                }),
              ),
            ],
          ),

          const SizedBox(height: 24),
          //*======== Peoducers
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SvgPicture.asset(
                    "assets/icons/ic_cinema.svg",
                    colorFilter: const ColorFilter.mode(
                      primary,
                      BlendMode.srcIn,
                    ),
                    height: 24,
                    width: 24,
                  ),
                  const SizedBox(width: 16),
                  const Expanded(child: _SectionTitle("PRODUCERS")),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                direction: Axis.horizontal,
                children: data.producers?.isNotEmpty == true
                    ? List.generate(data.producers?.length ?? 0, (index) {
                        return ActionChip(
                          onPressed: (data.producers![index].url ?? '').isEmpty
                              ? null
                              : () => onTap(data.producers![index].url!),
                          label: Text(data.producers![index].name ?? "---"),
                          color: const WidgetStatePropertyAll(tertiary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadiusGeometry.circular(8),
                            side: const BorderSide(color: primary, width: 1),
                          ),
                        );
                      })
                    : [const Text("No producers found.")],
              ),
            ],
          ),

          const SizedBox(height: 24),
          //*======= licensors
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SvgPicture.asset(
                    "assets/icons/ic_certificate.svg",
                    colorFilter: const ColorFilter.mode(
                      primary,
                      BlendMode.srcIn,
                    ),
                    height: 24,
                    width: 24,
                  ),
                  const SizedBox(width: 16),
                  const Expanded(child: _SectionTitle("LICENSORS")),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                direction: Axis.horizontal,
                children: data.licensors?.isNotEmpty == true
                    ? List.generate(data.licensors?.length ?? 0, (index) {
                        return ActionChip(
                          onPressed: (data.licensors![index].url ?? '').isEmpty
                              ? null
                              : () => onTap(data.licensors![index].url!),
                          label: Text(data.licensors![index].name ?? "---"),
                          color: const WidgetStatePropertyAll(tertiary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadiusGeometry.circular(8),
                            side: const BorderSide(color: primary, width: 1),
                          ),
                        );
                      })
                    : [const Text("No licensors found.")],
              ),
            ],
          ),

          const SizedBox(height: 24),

          //*========= sttreaming
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SvgPicture.asset(
                    "assets/icons/ic_live.svg",
                    colorFilter: const ColorFilter.mode(
                      primary,
                      BlendMode.srcIn,
                    ),
                    height: 24,
                    width: 24,
                  ),
                  const SizedBox(width: 16),
                  const Expanded(child: _SectionTitle("STREAMING")),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                direction: Axis.horizontal,
                children: data.streaming?.isNotEmpty == true
                    ? List.generate(data.streaming?.length ?? 0, (index) {
                        return ActionChip(
                          onPressed: (data.streaming![index].url ?? '').isEmpty
                              ? null
                              : () => onTap(data.streaming![index].url!),
                          label: Text(data.streaming![index].name ?? "---"),
                          color: const WidgetStatePropertyAll(tertiary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadiusGeometry.circular(8),
                            side: const BorderSide(color: primary, width: 1),
                          ),
                        );
                      })
                    : [const Text("No streaming platform found.")],
              ),
            ],
          ),

          const SizedBox(height: 24),

          //*========= external
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SvgPicture.asset(
                    "assets/icons/ic_external_link.svg",
                    colorFilter: const ColorFilter.mode(
                      primary,
                      BlendMode.srcIn,
                    ),
                    height: 24,
                    width: 24,
                  ),
                  const SizedBox(width: 16),
                  const Expanded(child: _SectionTitle("EXTERNAL")),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                direction: Axis.horizontal,
                children: data.external?.isNotEmpty == true
                    ? List.generate(data.external!.length, (index) {
                        return ActionChip(
                          onPressed: (data.external![index].url ?? '').isEmpty
                              ? null
                              : () => onTap(data.external![index].url!),
                          label: Text(externalLabels[index]),
                          color: const WidgetStatePropertyAll(tertiary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadiusGeometry.circular(8),
                            side: const BorderSide(color: primary, width: 1),
                          ),
                        );
                      })
                    : [const Text("No external links")],
              ),
            ],
          ),

          const SizedBox(height: 24),

          //*============ Related MEDIA
          Column(
            children: [
              //?TITLE
              Row(
                children: [
                  SvgPicture.asset(
                    "assets/icons/ic_chain.svg",
                    colorFilter: const ColorFilter.mode(
                      primary,
                      BlendMode.srcIn,
                    ),
                    height: 24,
                    width: 24,
                  ),
                  const SizedBox(width: 16),
                  const Expanded(child: _SectionTitle("RELATED MEDIA")),
                ],
              ),

              //? LIST OF RELATIONS
              Column(
                children: data.relations?.isNotEmpty == true
                    ? List.generate(data.relations?.length ?? 0, (index) {
                        return relatedMediaCard(
                          context: context,
                          entry: data.relations?[index].entry,
                          relation: data.relations?[index].relation,
                          onTap: (entry) => _openEntry(context, entry),
                        );
                      })
                    : [const Text("No related media")],
              ),
            ],
          ),

          const SizedBox(height: 24),
          //* ========= theme songs
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SvgPicture.asset(
                    "assets/icons/ic_music.svg",
                    colorFilter: const ColorFilter.mode(
                      primary,
                      BlendMode.srcIn,
                    ),
                    height: 24,
                    width: 24,
                  ),
                  const SizedBox(width: 16),
                  const Expanded(child: _SectionTitle("THEME SONGS")),
                ],
              ),
              const SizedBox(height: 16),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Column(
                  children: [
                    themeSongsCard(
                      context: context,
                      title: "OPENING THEMES",
                      songs: data.theme?.openings,
                      emptyText: "No opening theme songs",
                    ),
                    const SizedBox(height: 24),
                    themeSongsCard(
                      context: context,
                      title: "ENDING THEMES",
                      songs: data.theme?.endings,
                      emptyText: "No ending theme songs",
                    ),
                  ],
                ),
              ),
            ],
          ),
        ], //? end
      ),
    );
  }

  Widget themeSongsCard({
    required BuildContext context,
    required String title,
    required List<String?>? songs,
    required String emptyText,
  }) {
    final regex = RegExp(
      r'^(?:(?:\d+):\s*)?"(.+?)"\s*by\s*(.+?)(?:\s*\((eps.*?)\))?$',
    );

    return Column(
      children: [
        Row(
          children: [
            SvgPicture.asset(
              "assets/icons/ic_wave_sound.svg",
              colorFilter: const ColorFilter.mode(primary, BlendMode.srcIn),
              height: 20,
              width: 20,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: primary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Column(
          children: songs?.isNotEmpty == true
              ? List.generate(songs!.length, (index) {
                  final match = regex.firstMatch(songs[index] ?? '');
                  // a song written another way still shows, just not split up
                  final songTitle = match?.group(1) ?? songs[index] ?? '---';
                  final artist = match?.group(2);
                  final episodes = match?.group(3) ?? '';
                  final hasEpisodes = episodes.isNotEmpty;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4.0),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: secondary,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          children: [
                            Align(
                              alignment: AlignmentGeometry.topLeft,
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: BoxBorder.all(color: primary),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Text(
                                    (index + 1).toString(),
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(color: primary),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 1,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    songTitle,
                                    style: Theme.of(context).textTheme.bodyLarge
                                        ?.copyWith(color: white),
                                  ),
                                  if (artist != null)
                                    Text(
                                      artist,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodyMedium,
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (hasEpisodes)
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth:
                                      MediaQuery.sizeOf(context).width * 0.35,
                                ),
                                child: Chip(
                                  labelPadding: const EdgeInsets.all(0),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadiusGeometry.circular(
                                      8,
                                    ),
                                    side: const BorderSide(
                                      color: primary,
                                      width: 1,
                                    ),
                                  ),
                                  label: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.calendar_month,
                                        color: primary,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          episodes,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(color: primary),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                })
              : [Center(child: Text(emptyText))],
        ),
      ],
    );
  }

  Widget relatedMediaCard({
    required BuildContext context,
    required List<EntryModel>? entry,
    required String? relation,
    required void Function(EntryModel) onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          (relation ?? '---').toUpperCase(),
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(color: primary),
        ),
        const SizedBox(height: 4),
        Column(
          children: entry?.isNotEmpty == true
              ? List.generate(entry?.length ?? 0, (index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: InkWell(
                      onTap: () => onTap(entry![index]),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          CustomImageNetwork(
                            entry?[index].images?.jpg?.image_url ?? '',
                            height: 140,
                            width: 120,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 1,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (entry?[index].media_type ?? '---')
                                      .toUpperCase(),
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: primarySoft,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                Text(
                                  entry?[index].name ?? 'No title',
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: inversePrimary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                })
              : [const Text("No entries found")],
        ),

        const SizedBox(height: 16),
      ],
    );
  }
}

/// Shrinks instead of breaking the word with large text.
class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(color: white),
      ),
    );
  }
}
