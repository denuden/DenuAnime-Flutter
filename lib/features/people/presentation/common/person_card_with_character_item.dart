import 'package:denuanime/features/anime/domain/entities/anime_characters_model.dart';
import 'package:denuanime/features/anime/presentation/anime_character_details_view.dart';
import 'package:denuanime/features/common/presentation/custom_image_network.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';

/* *
* USED IN; 
*  anime details view -> card of person with character
*/
class PersonCardWithCharacterItem extends StatelessWidget {
  final AnimeCharactersModel animeCharactersModel;
  const PersonCardWithCharacterItem({
    super.key,
    required this.animeCharactersModel,
  });

  void _navigateToCharacterDetails(BuildContext context, int id, String role) {
    Navigator.of(
      context,
    ).push(AnimeCharacterDetailsView.route(id: id, role: role));
  }

  @override
  Widget build(BuildContext context) {
    final voiceActors = animeCharactersModel.voice_actors;

    final jpVA =
        voiceActors?.where((va) => va.language == "Japanese").firstOrNull ??
        voiceActors?.firstOrNull;

    return InkWell(
      onTap: () {
        _navigateToCharacterDetails(
          context,
          animeCharactersModel.character?.mal_id ?? 0,
          animeCharactersModel.role ?? '---',
        );
      },
      child: Card.filled(
        elevation: 16,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: white.withValues(alpha: 0.2)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsetsGeometry.all(8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              //? ===== Anime character
              Expanded(
                flex: 5,
                child: Row(
                  children: [
                    ClipOval(
                      child: CustomImageNetwork(
                        animeCharactersModel
                                .character
                                ?.images
                                ?.jpg
                                ?.image_url ??
                            '',
                        height: 80,
                        width: 80,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            animeCharactersModel.character?.name ?? 'Unknown',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: white,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            animeCharactersModel.role ?? '---',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              //? ===== VA
              Expanded(
                flex: 4,
                child: Column(
                  children: [
                    //* ==========card
                    Container(
                      decoration: BoxDecoration(
                        border: BoxBorder.all(color: tertiary),
                        color: glass,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsetsGeometry.symmetric(
                          vertical: 4,
                          horizontal: 4,
                        ),
                        //*=== details
                        child: jpVA == null
                            ? const Center(child: Text("No VA found"))
                            : Row(
                                children: [
                                  ClipOval(
                                    child: CustomImageNetwork(
                                      jpVA.person?.images?.jpg?.image_url ?? '',
                                      width: 50,
                                      height: 50,
                                    ),
                                  ),

                                  const SizedBox(width: 8),

                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          jpVA.language ?? '---',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: primaryLight,
                                                fontWeight: FontWeight.w500,
                                              ),
                                        ),
                                        Text(
                                          jpVA.person?.name ?? '---',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: white,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),

                    //*======= other actors
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            switch (voiceActors?.length ?? 0) {
                              1 => "1 voice actor",
                              final count => "$count voice actors",
                            },
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.keyboard_arrow_right, size: 14),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
