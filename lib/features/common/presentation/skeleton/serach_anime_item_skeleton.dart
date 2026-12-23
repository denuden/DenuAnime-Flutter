import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

class SerachAnimeItemSkeleton extends StatelessWidget {
  const SerachAnimeItemSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      child: Card.filled(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadiusGeometry.circular(AppRadius.card),
        ),
        child: Column(
          children: [
            //* === imgae
            // image takes what's left, so bigger text never overflows the cell
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadiusGeometry.circular(8),
                child: Bone(
                  height: double.infinity,
                  width: double.infinity,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
              ),
            ),
            const SizedBox(height: 16),
            //* ======= Anime titles
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No english title',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Row(
                    children: [
                      const Icon(Icons.star, color: primary, size: 16),
                      Text(
                        "----",
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: inversePrimary),
                      ),
                      Expanded(
                        child: Text(
                          "${'-=-'}, ${'--='}",
                          maxLines: 1,
                          textAlign: TextAlign.end,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                letterSpacing: 0.1,
                                color: inversePrimary,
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
