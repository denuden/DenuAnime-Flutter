import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/anime/presentation/common/anime_favorite_button.dart';
import 'package:denuanime/features/common/presentation/custom_image_network.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';

/* *
* USED IN; 
*  home view -> Carousel
*/
class AnimeCarouselItem extends StatelessWidget {
  final AnimeDetailsModel animeDetails;
  final bool shouldShowDetails;
  final void Function() onTap;
  final void Function(bool) onFavorites;
  const AnimeCarouselItem({
    super.key,
    required this.animeDetails,
    required this.shouldShowDetails,
    required this.onTap,
    required this.onFavorites,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final showDetails = shouldShowDetails && constraints.maxWidth >= 200;
        return SizedBox.expand(
          child: Stack(
            children: [
              //* picture
              CustomImageNetwork(
                animeDetails.images?.jpg?.large_image_url ?? '',
                height: double.infinity,
              ),

              //* gradient
              Container(
                height: double.infinity,
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentGeometry.topCenter,
                    end: AlignmentGeometry.bottomCenter,
                    colors: [Colors.black12, Colors.black87],
                  ),
                ),
              ),

              //* Details
              if (showDetails)
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Align(
                        alignment: AlignmentGeometry.topLeft,
                        child: Text(
                          (animeDetails.title_english ?? animeDetails.title) ??
                              'No english title',
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w500,
                                color: white,
                              ),
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              "${animeDetails.episodes ?? 'Unknown'} eps",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),

                          Flexible(
                            child: Text(
                              animeDetails.status ?? "Unknown",
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),

                          Flexible(
                            child: Text(
                              "${animeDetails.year ?? '0000'}, ${animeDetails.season ?? '---'}",
                              textAlign: TextAlign.end,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              "Score: ${animeDetails.score ?? '---'}",
                              style: Theme.of(context).textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Flexible(
                            child: Text(
                              "Rank ${animeDetails.rank ?? '---'}",
                              style: Theme.of(context).textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Flexible(
                            child: Text(
                              animeDetails.rating ?? 'Unknown Rating',
                              style: Theme.of(context).textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

              //* Tap layer: covers the card, splash renders over image + text
              Positioned.fill(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(onTap: onTap),
                ),
              ),

              //*Chips for genre
              if (showDetails)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 4,
                          runSpacing: -8,
                          children: List.generate(
                            animeDetails.genres?.length ?? 0,
                            (index) => Chip(
                              backgroundColor: primaryDark,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadiusGeometry.circular(8),
                                side: const BorderSide(
                                  color: Colors.transparent,
                                ),
                              ),
                              padding: EdgeInsets.zero,
                              label: Text(
                                animeDetails.genres?[index].name ?? "---",
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: white, fontSize: 10),
                              ),
                            ),
                          ),
                        ),
                      ),

                      FavoriteButton(
                        anime: animeDetails,
                        onPressed: (isFav) {
                          onFavorites(isFav);
                        },
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
