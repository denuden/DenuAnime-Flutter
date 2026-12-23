import 'package:denuanime/features/auth/presentation/views/login_view.dart';
import 'package:denuanime/features/common/presentation/icon_message.dart';
import 'package:flutter/material.dart';

/// Shown to guests on pages that need an account.
class SignInMessage extends StatelessWidget {
  final IconData icon;
  final String message;

  const SignInMessage({super.key, required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return IconMessage(
      icon: icon,
      title: "You're not signed in",
      message: message,
      actionIcon: Icons.login,
      actionLabel: "Sign in",
      onAction: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<LoginView>(builder: (_) => const LoginView())),
    );
  }
}
