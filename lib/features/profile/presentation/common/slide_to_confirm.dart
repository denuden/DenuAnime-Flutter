import 'dart:math' as math;

import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';

/// Dragging the handle to the end confirms, so it can't happen by accident.
/// Screen readers get a button that asks once more instead.
class SlideToConfirm extends StatefulWidget {
  final String label;

  /// What the button is called for screen readers, e.g. "Delete account".
  final String action;
  final VoidCallback onConfirmed;
  final bool isBusy;

  const SlideToConfirm({
    super.key,
    required this.label,
    required this.action,
    required this.onConfirmed,
    this.isBusy = false,
  });

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm> {
  static const _size = 56.0;
  double _offset = 0;

  Future<void> _askOnceMore() async {
    final isSure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: secondary,
        title: Text('${widget.action}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(widget.action),
          ),
        ],
      ),
    );
    if (isSure == true && mounted) widget.onConfirmed();
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = widget.isBusy;
    return Semantics(
      button: true,
      enabled: !isBusy,
      liveRegion: isBusy,
      label: isBusy ? 'Please wait' : widget.action,
      onTap: isBusy ? null : _askOnceMore,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final end = math.max(0.0, constraints.maxWidth - _size);
          return Container(
            height: _size,
            decoration: BoxDecoration(
              color: error.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(_size / 2),
              border: Border.all(color: error),
            ),
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: _size, right: 16),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(widget.label),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: Offset(isBusy ? end : _offset, 0),
                  child: GestureDetector(
                    onHorizontalDragUpdate: isBusy
                        ? null
                        : (details) => setState(() {
                            _offset = (_offset + details.delta.dx).clamp(
                              0.0,
                              end,
                            );
                          }),
                    onHorizontalDragCancel: () => setState(() => _offset = 0),
                    onHorizontalDragEnd: isBusy
                        ? null
                        : (_) {
                            final isConfirmed = _offset >= end * .9;
                            setState(() => _offset = 0);
                            if (isConfirmed) widget.onConfirmed();
                          },
                    child: Container(
                      width: _size,
                      height: _size,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: error,
                        shape: BoxShape.circle,
                      ),
                      child: isBusy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: white,
                              ),
                            )
                          : const Icon(Icons.chevron_right, color: white),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
