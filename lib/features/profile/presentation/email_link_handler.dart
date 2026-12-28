import 'dart:async';

import 'package:denuanime/features/auth/domain/entities/auth_failure.dart';
import 'package:denuanime/features/common/presentation/dialog/show_loading_dialog.dart';
import 'package:denuanime/features/profile/domain/entities/email_link.dart';
import 'package:denuanime/features/profile/domain/repositories/profile_repo.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';

/// Finishes verify and change-email links that open the app. It goes above
/// MaterialApp, which would otherwise look for a page named after the link.
class EmailLinkHandler extends StatefulWidget {
  final ProfileRepo profileRepo;
  final GlobalKey<NavigatorState> navigatorKey;
  final GlobalKey<ScaffoldMessengerState> messengerKey;
  final Widget child;

  const EmailLinkHandler({
    super.key,
    required this.profileRepo,
    required this.navigatorKey,
    required this.messengerKey,
    required this.child,
  });

  @override
  State<EmailLinkHandler> createState() => _EmailLinkHandlerState();
}

class _EmailLinkHandlerState extends State<EmailLinkHandler>
    with WidgetsBindingObserver {
  bool _isOpening = false;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance..addObserver(this);
    // the link that started the app
    final uri = Uri.tryParse(binding.platformDispatcher.defaultRouteName);
    if (uri != null && EmailLink.isEmailLink(uri)) {
      binding.addPostFrameCallback((_) => _open(uri));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // a link tapped while the app is already open
  @override
  Future<bool> didPushRouteInformation(RouteInformation info) async {
    if (!EmailLink.isEmailLink(info.uri)) return false;
    unawaited(_open(info.uri));
    return true;
  }

  Future<void> _open(Uri uri) async {
    final context = widget.navigatorKey.currentContext;
    if (_isOpening || context == null) return;
    _isOpening = true;
    final loading = showLoadingDialog(
      context,
      message: 'Checking your link...',
    );
    final link = EmailLink.parse(uri);
    final AuthFailure? failure;
    try {
      failure = await _finish(link);
    } finally {
      hideLoadingDialog(loading);
      _isOpening = false;
    }

    if (failure == null && link!.isEmailChange) {
      // the session has ended, so every page closes, a dialog too
      widget.messengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Email changed. Sign in with your new email.'),
          ),
        );
      return;
    }
    // a dialog, because a snackbar would be hidden behind an open sheet
    final page = widget.navigatorKey.currentContext;
    if (page == null || !page.mounted) return;
    unawaited(
      showDialog<void>(
        context: page,
        builder: (context) => AlertDialog(
          backgroundColor: secondary,
          content: Text(failure?.message ?? 'Email verified'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
  }

  Future<AuthFailure?> _finish(EmailLink? link) async {
    if (link == null) {
      return const AuthFailure("Couldn't open this link. Please try again.");
    }
    try {
      await widget.profileRepo.openEmailLink(link);
      return null;
    } on AuthFailure catch (e) {
      return e;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
