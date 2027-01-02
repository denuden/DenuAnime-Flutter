import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';

/// The frame of the genre and producer pickers: title, close button, scrolling
/// content and Apply.
class PickerDialog extends StatelessWidget {
  final String title;

  /// Back or a tap outside asks first when true.
  final bool hasChanges;
  final VoidCallback onApply;
  final List<Widget> children;

  const PickerDialog({
    super.key,
    required this.title,
    required this.hasChanges,
    required this.onApply,
    required this.children,
  });

  Future<void> _confirmDiscard(BuildContext context) async {
    final isDiscarded = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: background,
        // landscape with the keyboard open has no room for all of it
        scrollable: true,
        title: const Text('Discard your changes?'),
        content: const Text("Your choices here haven't been applied yet."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep choosing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (isDiscarded == true && context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    // small screen with the keyboard open: a fixed Apply would hide the list,
    // so it scrolls with the rest until a drag closes the keyboard
    final isShort =
        keyboard > 0 && MediaQuery.sizeOf(context).height - keyboard < 400;

    // Apply
    final apply = SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: onApply,
        icon: const Icon(Icons.check),
        label: const Text('Apply'),
      ),
    );

    return PopScope(
      canPop: !hasChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard(context);
      },
      child: Dialog(
        backgroundColor: theme.colorScheme.secondary,
        insetPadding: EdgeInsets.symmetric(
          horizontal: 24,
          vertical: keyboard > 0 ? 8 : 40,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 650),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 20,
              vertical: isShort ? 8 : 20,
            ),
            child: Column(
              children: [
                // scrolls together: with the keyboard open there is little room
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header
                        Row(
                          children: [
                            Expanded(
                              // large text shrinks instead of breaking a word
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  title,
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Close',
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                        SizedBox(height: isShort ? 4 : 12),
                        ...children,
                        if (isShort) ...[const SizedBox(height: 16), apply],
                      ],
                    ),
                  ),
                ),
                if (!isShort) ...[const SizedBox(height: 16), apply],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
