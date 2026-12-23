import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';

/// Titles at the bottom of a details page's collapsing picture. They fade as
/// the header closes, and shrink when large text would reach the buttons above.
class HeaderTitles extends StatelessWidget {
  /// Height of the open header, without the status bar.
  final double expandedHeight;

  /// 0 when the header is open, 1 when it is closed.
  final double collapse;
  final List<Widget> children;

  const HeaderTitles({
    super.key,
    required this.expandedHeight,
    required this.collapse,
    required this.children,
  });

  /// [currentHeight] includes the status bar, as the header's own does.
  static double collapseOf(
    BuildContext context, {
    required double currentHeight,
    required double expandedHeight,
  }) {
    final closed = kToolbarHeight + MediaQuery.paddingOf(context).top;
    final range = expandedHeight - kToolbarHeight;
    if (range <= 0) return 1;
    return (1 - (currentHeight - closed) / range).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final cutout = MediaQuery.paddingOf(context);
    final width =
        MediaQuery.sizeOf(context).width -
        AppSpacing.md * 2 -
        cutout.left -
        cutout.right;

    return Positioned(
      left: AppSpacing.md + cutout.left,
      bottom: 20,
      child: Opacity(
        opacity: 1 - collapse,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: width,
            maxHeight: expandedHeight - kToolbarHeight - 20,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.bottomLeft,
            child: SizedBox(
              width: width,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
