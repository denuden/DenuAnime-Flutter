import 'package:denuanime/features/profile/domain/cubits/profile_cubit.dart';
import 'package:denuanime/features/profile/presentation/common/password_field.dart';
import 'package:denuanime/features/profile/presentation/common/profile_form_sheet.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Returns true once Firebase has accepted the password.
Future<bool> showConfirmPasswordDialog(BuildContext context) async {
  final cubit = context.read<ProfileCubit>();
  final isConfirmed = await showDialog<bool>(
    context: context,
    builder: (_) =>
        BlocProvider.value(value: cubit, child: const _ConfirmPassword()),
  );
  return isConfirmed ?? false;
}

class _ConfirmPassword extends StatefulWidget {
  const _ConfirmPassword();

  @override
  State<_ConfirmPassword> createState() => _ConfirmPasswordState();
}

class _ConfirmPasswordState extends State<_ConfirmPassword> {
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_password.text.isEmpty) {
      setState(() => _error = 'Please enter your password.');
      return;
    }
    setState(() => _error = null);
    final result = await context.read<ProfileCubit>().reauthenticate(
      _password.text,
    );
    if (!mounted) return;
    if (result is ProfileDone) {
      Navigator.pop(context, true);
    } else if (result is ProfileFailed) {
      setState(() => _error = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = context.watch<ProfileCubit>().state;
    return PopScope(
      canPop: !isBusy,
      child: AlertDialog(
        backgroundColor: secondary,
        scrollable: true,
        title: const Text("Confirm it's you"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('For your security, enter your password to continue.'),
            const SizedBox(height: AppSpacing.md),
            PasswordField(
              controller: _password,
              label: 'Password',
              onSubmitted: _confirm,
            ),
            if (_error != null) ProfileError(_error!),
          ],
        ),
        actions: [
          TextButton(
            onPressed: isBusy ? null : () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: isBusy ? null : _confirm,
            child: isBusy ? const ButtonSpinner() : const Text('Continue'),
          ),
        ],
      ),
    );
  }
}
