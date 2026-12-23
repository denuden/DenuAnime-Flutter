import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';

/// Line above the Favorites and Recents lists. The second text moves to its own
/// line when both don't fit.
class SyncedListHeader extends StatelessWidget {
  final String label;
  final bool isSyncing;

  const SyncedListHeader({
    super.key,
    required this.label,
    this.isSyncing = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style?.copyWith(
              color: inversePrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            isSyncing ? "Syncing..." : "Synced across devices",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ],
      ),
    );
  }
}
