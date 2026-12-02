import 'package:denuanime/features/anime/domain/entities/genre_model.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';

class GenreItem extends StatelessWidget {
  const GenreItem({
    super.key,
    required this.genre,
    this.onSelect,
    this.size = GenreItemSize.normal,
    this.backgroundColor,
    this.selectedBackgroundColor,
    this.textColor,
    this.selectedTextColor,
    this.shape,
    this.side,
  });

  final GenreModel genre;

  /// Leave null for a display-only chip.
  final ValueChanged<bool>? onSelect;

  final GenreItemSize size;

  final Color? backgroundColor;
  final Color? selectedBackgroundColor;
  final Color? textColor;
  final Color? selectedTextColor;

  final OutlinedBorder? shape;
  final BorderSide? side;
  @override
  Widget build(BuildContext context) {
    final bool isSmall = size == GenreItemSize.small;
    final chipSide =
        side ?? BorderSide(color: Theme.of(context).colorScheme.outline);
    final chipShape =
        shape ??
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        );
    final padding = isSmall
        ? const EdgeInsets.symmetric(horizontal: 4, vertical: 2)
        : const EdgeInsets.symmetric(horizontal: 8, vertical: 4);
    final bg = backgroundColor ?? Theme.of(context).colorScheme.secondary;
    final labelStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
      fontSize: isSmall ? 10 : 12,
      fontWeight: FontWeight.w500,
      color: genre.is_selected
          ? (selectedTextColor ?? background)
          : (textColor ?? inversePrimary),
    );
    final label = Text(genre.name ?? "---");

    if (onSelect == null) {
      return Chip(
        side: chipSide,
        shape: chipShape,
        padding: padding,
        backgroundColor: bg,
        labelStyle: labelStyle,
        label: label,
      );
    }

    return ChoiceChip(
      side: chipSide,
      shape: chipShape,
      padding: padding,
      backgroundColor: bg,
      selectedColor:
          selectedBackgroundColor ?? Theme.of(context).colorScheme.primary,
      labelStyle: labelStyle,
      label: label,
      selected: genre.is_selected,
      onSelected: onSelect,
    );
  }
}

enum GenreItemSize { normal, small }
