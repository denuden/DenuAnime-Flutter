import 'package:flutter/material.dart';

/// Runs a pull-to-refresh and says so when it failed: the old content stays on
/// screen, so without this it would look refreshed. Each load returns the
/// reason it failed, or null.
Future<void> refreshWithMessage(
  BuildContext context,
  List<Future<String?>> loads,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final reasons = (await Future.wait(loads)).nonNulls;
  if (reasons.isEmpty || !context.mounted) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          "Couldn't refresh. ${reasons.first}",
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
}
