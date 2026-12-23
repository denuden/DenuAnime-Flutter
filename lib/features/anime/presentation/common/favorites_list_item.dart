import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/features/anime/presentation/common/anime_favorite_button.dart';
import 'package:denuanime/features/anime/presentation/common/anime_status_chip.dart';
import 'package:denuanime/features/anime/presentation/common/more_options.dart';
import 'package:denuanime/features/common/presentation/custom_image_network.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';

class FavoritesListItem extends StatelessWidget {
  final AnimeDetailsModel animeDetailsModel;
  final VoidCallback onTap;
  final void Function(bool) onPressedFavorite;
  const FavoritesListItem({
    super.key,
    required this.animeDetailsModel,
    required this.onTap,
    required this.onPressedFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Row(
          children: [
            //*image
            CustomImageNetwork(
              animeDetailsModel.images?.jpg?.large_image_url ?? '',
              height: 150,
              width: 100,
            ),
            //* info
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    animeDetailsModel.seasonText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: primaryDark,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    animeDetailsModel.displayTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.titleSmall?.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  //* ------ status chip
                  Wrap(
                    spacing: 16,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star, color: primary, size: 24),
                          const SizedBox(width: 4),
                          Text(
                            animeDetailsModel.scoreText,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(color: primaryDark),
                          ),
                        ],
                      ),
                      AnimeStatusChip(animeDetailsModel: animeDetailsModel),
                    ],
                  ),

                  if (animeDetailsModel.added_at != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      "Added ${animeDetailsModel.added_at}",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),

            //*favorite button
            const SizedBox(width: 8),
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                MoreOptions(
                  malId: animeDetailsModel.mal_id ?? -1,
                  shouldShowOptions: true,
                ),
                FavoriteButton(
                  anime: animeDetailsModel,
                  onPressed: onPressedFavorite,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
