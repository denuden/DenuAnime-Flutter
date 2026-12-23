import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/anime/presentation/common/anime_favorite_button.dart';
import 'package:denuanime/features/anime/presentation/common/anime_status_chip.dart';
import 'package:denuanime/features/anime/presentation/common/more_options.dart';
import 'package:denuanime/features/common/presentation/custom_image_network.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';

// 2 columns on phones, more on wider screens.
const animeGridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
  maxCrossAxisExtent: 220,
  mainAxisExtent: 350,
  mainAxisSpacing: 8,
  crossAxisSpacing: 4,
);

class AnimeGridItem extends StatelessWidget {
  final AnimeDetailsModel data;
  final bool shouldShowOptions;
  final void Function(int) onNavigateToAnimeDetails;
  final void Function(bool) onAddtoFavorites;

  const AnimeGridItem({
    super.key,
    required this.data,
    required this.onNavigateToAnimeDetails,
    required this.onAddtoFavorites,
    this.shouldShowOptions = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card.filled(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadiusGeometry.circular(AppRadius.card),
      ),
      child: InkWell(
        onTap: () {
          onNavigateToAnimeDetails(data.mal_id ?? -1);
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
                  colors: [Colors.transparent, Colors.black87],
                  stops: [0.4, 1],
                ),
              ),
            ),

            //* ======= favorites button
            Positioned(
              right: 0,
              top: 0,
              child: FavoriteButton(
                anime: data,
                onPressed: (isFav) {
                  onAddtoFavorites(isFav);
                },
              ),
            ),

            //* ========== more vert options
            Positioned(
              left: 0,
              top: 0,
              child: MoreOptions(
                malId: data.mal_id ?? -1,
                shouldShowOptions: shouldShowOptions,
              ),
            ),

            //* ======= Anime titles
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  //* ======== status
                  AnimeStatusChip(animeDetailsModel: data),
                  const SizedBox(height: 12),
                  Text(
                    data.displayTitle,
                    style: Theme.of(context).textTheme.titleSmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.star, color: primary, size: 16),
                      // shrinks only with very large text
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 48),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            data.scoreText,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: primarySoft,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          data.seasonText,
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,

                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                letterSpacing: 0.1,
                                color: primarySoft,
                                fontWeight: FontWeight.w600,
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
  }
}
