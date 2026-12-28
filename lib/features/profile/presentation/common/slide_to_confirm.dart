import 'dart:math' as math;

import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';

/// Dragging the handle to the end confirms, so it can't happen by accident.
/// Screen readers get a normal button instead.
class SlideToConfirm extends StatefulWidget {
  final String label;
  final VoidCallback onConfirmed;
  final bool isBusy;

  const SlideToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.isBusy = false,
  });

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm> {
  static const _size = 56.0;
  double _offset = 0;

  @override
  Widget build(BuildContext context) {
    final isBusy = widget.isBusy;
    return Semantics(
      button: true,
      enabled: !isBusy,
      label: widget.label,
      onTap: isBusy ? null : widget.onConfirmed,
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
