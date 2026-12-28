import 'dart:async';

import 'package:denuanime/features/auth/domain/entities/auth_failure.dart';
import 'package:denuanime/features/common/presentation/dialog/show_loading_dialog.dart';
import 'package:denuanime/features/profile/domain/entities/email_link.dart';
import 'package:denuanime/features/profile/domain/repositories/profile_repo.dart';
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
    final String message;
    try {
      message = await _finish(uri);
    } finally {
      hideLoadingDialog(loading);
      _isOpening = false;
    }
    widget.messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<String> _finish(Uri uri) async {
    final link = EmailLink.parse(uri);
    if (link == null) return "Couldn't open this link. Please try again.";
    try {
      await widget.profileRepo.openEmailLink(link);
      return link.isEmailChange
          ? 'Email changed. Sign in with your new email.'
          : 'Email verified';
    } on AuthFailure catch (e) {
      return e.message;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
