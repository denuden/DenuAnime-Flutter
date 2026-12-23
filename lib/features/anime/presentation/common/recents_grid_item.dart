import 'package:denuanime/features/anime/domain/entities/recent_anime_model.dart';
import 'package:denuanime/features/anime/presentation/common/visited_row.dart';
import 'package:denuanime/features/common/presentation/custom_image_network.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/visited_label.dart';
import 'package:flutter/material.dart';

class RecentsGridItem extends StatelessWidget {
  final RecentAnimeModel anime;
  final VoidCallback onTap;

  const RecentsGridItem({super.key, required this.anime, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final visited = anime.date_visited;
    final season = [
      anime.season?.toUpperCase(),
      anime.year,
    ].nonNulls.join(', ');

    // one screen-reader button with the title in it
    return MergeSemantics(
      child: Card.filled(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            //* === image
            CustomImageNetwork(anime.image_url ?? '', height: 350),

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

            //* ======= visited, title, score, season
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (visited != null) VisitedRow(text: visitedLabel(visited)),
                  const SizedBox(height: 6),
                  Text(
                    anime.title ?? 'Unknown Title',
                    style: textTheme.titleSmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.star, color: primary, size: 16),
                      Text(
                        anime.score?.toString() ?? '--',
                        style: textTheme.bodySmall?.copyWith(
                          color: primarySoft,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          season.isEmpty ? '--' : season,
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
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

            // on top of the poster, or its ripple would be hidden behind it
            Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: onTap),
            ),
          ],
        ),
      ),
    );
  }
}
