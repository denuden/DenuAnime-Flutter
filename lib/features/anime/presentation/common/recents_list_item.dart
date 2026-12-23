import 'package:denuanime/utils/anime_labels.dart';
import 'package:denuanime/features/anime/domain/entities/recent_anime_model.dart';
import 'package:denuanime/features/anime/presentation/common/visited_row.dart';
import 'package:denuanime/features/common/presentation/custom_image_network.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/visited_label.dart';
import 'package:flutter/material.dart';

class RecentsListItem extends StatelessWidget {
  final RecentAnimeModel anime;
  final VoidCallback onTap;

  const RecentsListItem({super.key, required this.anime, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final visited = anime.date_visited;
    final season = seasonLabel(anime.season, anime.year);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Row(
        children: [
          //*image
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: CustomImageNetwork(
              anime.image_url ?? '',
              height: 150,
              width: 100,
            ),
          ),
          //* info
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (season != null)
                  Text(
                    season,
                    style: textTheme.titleSmall?.copyWith(
                      color: primaryDark,
                      fontSize: 12,
                    ),
                  ),
                Text(
                  anime.title ?? 'Unknown Title',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.star, color: primary, size: 20),
                    const SizedBox(width: 4),
                    Text(
                      scoreLabel(anime.score),
                      style: textTheme.titleSmall?.copyWith(
                        color: primaryDark,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                if (visited != null) ...[
                  const SizedBox(height: 6),
                  VisitedRow(text: visitedSentence(visited)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
