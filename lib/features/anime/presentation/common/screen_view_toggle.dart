import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';

enum ScreenView { list, grid }

/// Grid/list switch in the app bar of Favorites and Recents.
class ScreenViewToggle extends StatelessWidget {
  final ScreenView selected;
  final ValueChanged<ScreenView> onChanged;

  const ScreenViewToggle({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<ScreenView>(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return Colors.transparent;
        }),
        foregroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.selected)) return background;
          return white;
        }),
      ),
      segments: const <ButtonSegment<ScreenView>>[
        ButtonSegment<ScreenView>(
          value: ScreenView.grid,
          tooltip: 'Grid view',
          icon: Icon(Icons.grid_view),
        ),
        ButtonSegment<ScreenView>(
          value: ScreenView.list,
          tooltip: 'List view',
          icon: Icon(Icons.list),
        ),
      ],
      selected: <ScreenView>{selected},
      onSelectionChanged: (newSelection) => onChanged(newSelection.first),
    );
  }
}
