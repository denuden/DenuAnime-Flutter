import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';

/// Clock icon and when the anime was visited.
class VisitedRow extends StatelessWidget {
  final String text;

  const VisitedRow({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.schedule, color: primarySoft, size: 14),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: primarySoft),
          ),
        ),
      ],
    );
  }
}
