import 'package:denuanime/features/profile/domain/cubits/profile_cubit.dart';
import 'package:denuanime/features/profile/presentation/common/password_field.dart';
import 'package:denuanime/features/profile/presentation/common/profile_form_sheet.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class UpdatePasswordSheet extends StatefulWidget {
  const UpdatePasswordSheet({super.key});

  @override
  State<UpdatePasswordSheet> createState() => _UpdatePasswordSheetState();
}

class _UpdatePasswordSheetState extends State<UpdatePasswordSheet> {
  final _password = TextEditingController();
  final _again = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    _again.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProfileFormSheet(
    title: 'Update password',
    text: 'Use at least 8 characters, with letters and numbers.',
    buttonLabel: 'Update password',
    onSave: () => context.read<ProfileCubit>().updatePassword(_password.text),
    doneMessage: () => 'Password updated',
    fields: (save) => [
      PasswordField(
        controller: _password,
        label: 'New password',
        isNew: true,
        validator: (value) {
          final password = value ?? '';
          if (password.isEmpty) return 'Please enter a new password.';
          final isStrong =
              password.length >= 8 &&
              password.contains(RegExp(r'\p{L}', unicode: true)) &&
              password.contains(RegExp(r'\d'));
          return isStrong
              ? null
              : 'Use at least 8 characters, with letters and numbers.';
        },
      ),
      const SizedBox(height: AppSpacing.md),
      PasswordField(
        controller: _again,
        label: 'New password again',
        onSubmitted: save,
        isNew: true,
        validator: (value) =>
            value == _password.text ? null : "The passwords don't match.",
      ),
    ],
  );
}
