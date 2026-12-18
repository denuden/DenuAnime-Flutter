import 'package:flutter/widgets.dart';

/// Scrolls back to a section's top when it sits above the screen.
/// Call it when collapsing long text ("Hide"): without it the text shrinks
/// above the viewport and the page jumps past the section. keepVisibleAtStart
/// does nothing if the top is already visible, and the viewport subtracts
/// pinned app bars, so the top lands just under them.
void revealSectionTop(GlobalKey key) {
  final context = key.currentContext;
  if (context == null) return;
  Scrollable.ensureVisible(
    context,
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeInOut,
    alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
  );
}
