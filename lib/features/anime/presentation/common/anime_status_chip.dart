import 'package:denuanime/features/anime/domain/entities/anime_details_model.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';

class AnimeStatusChip extends StatelessWidget {
  final AnimeDetailsModel animeDetailsModel;
  const AnimeStatusChip({super.key, required this.animeDetailsModel});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (animeDetailsModel.watch_state == "finished")
          Flexible(
            child: Chip(
              materialTapTargetSize:
                  MaterialTapTargetSize.shrinkWrap, // drops the 48px tap area
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              labelPadding: const EdgeInsets.symmetric(horizontal: 12),

              color: const WidgetStatePropertyAll(white),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadiusGeometry.circular(16),
              ),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check, color: background, size: 18),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      "Watched",
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: background,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        if (animeDetailsModel.watch_state == "unfinished")
          Flexible(
            child: Chip(
              materialTapTargetSize:
                  MaterialTapTargetSize.shrinkWrap, // drops the 48px tap area
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              labelPadding: const EdgeInsets.symmetric(horizontal: 12),

              color: const WidgetStatePropertyAll(Colors.transparent),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadiusGeometry.circular(16),
              ),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.schedule, size: 18),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      "Up Next",
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
