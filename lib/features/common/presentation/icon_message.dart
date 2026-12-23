import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';

/// Full-page message with a circled icon and one button.
class IconMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final IconData actionIcon;
  final String actionLabel;
  final VoidCallback onAction;

  const IconMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.actionIcon,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.md,
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: primary),
              ),
              child: Icon(icon, color: primary),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                foregroundColor: background,
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              icon: Icon(actionIcon, color: background),
              onPressed: onAction,
              label: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}
