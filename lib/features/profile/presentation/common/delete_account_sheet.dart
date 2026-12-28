import 'dart:math' as math;

import 'package:denuanime/features/auth/domain/entities/app_user_model.dart';
import 'package:denuanime/features/profile/domain/cubits/profile_cubit.dart';
import 'package:denuanime/features/profile/presentation/common/password_field.dart';
import 'package:denuanime/features/profile/presentation/common/profile_form_sheet.dart';
import 'package:denuanime/features/profile/presentation/common/slide_to_confirm.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DeleteAccountSheet extends StatefulWidget {
  final AppUserModel user;

  const DeleteAccountSheet({super.key, required this.user});

  @override
  State<DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends State<DeleteAccountSheet> {
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final hasPassword = widget.user.hasPassword;
    if (hasPassword && _password.text.isEmpty) {
      setState(() => _error = 'Please enter your password.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    // deleting signs out, which closes this sheet and the page under it
    final messenger = ScaffoldMessenger.of(context);
    final result = await context.read<ProfileCubit>().deleteAccount(
      password: hasPassword ? _password.text : null,
    );
    if (result is ProfileDone) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Your account was deleted')),
        );
    } else if (result is ProfileFailed && mounted) {
      setState(() => _error = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = widget.user.email ?? 'your account';
    return ProfileSheetBody(
      title: 'Delete account',
      text:
          "This permanently deletes your account, favorites and recents. It can't be undone.",
      children: [
        Text(
          widget.user.hasPassword
              ? 'Enter the password for $email, then slide to delete.'
              : 'Slide to delete, then choose $email again to confirm.',
        ),
        if (widget.user.hasPassword) ...[
          const SizedBox(height: AppSpacing.md),
          PasswordField(
            controller: _password,
            label: 'Password',
            onSubmitted: () {},
          ),
        ],
        if (_error != null) ProfileError(_error!),
        const SizedBox(height: AppSpacing.lg),
        Padding(
          // clear of Android's back gesture, which starts at the screen's edge
          padding: EdgeInsets.symmetric(
            horizontal: math.max(
              0,
              MediaQuery.systemGestureInsetsOf(context).left - AppSpacing.md,
            ),
          ),
          child: SlideToConfirm(
            label: 'Slide to delete',
            action: 'Delete account',
            isBusy: context.watch<ProfileCubit>().state,
            onConfirmed: _delete,
          ),
        ),
      ],
    );
  }
}
