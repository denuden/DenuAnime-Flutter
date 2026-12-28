import 'package:denuanime/features/profile/domain/cubits/profile_cubit.dart';
import 'package:denuanime/features/profile/presentation/common/confirm_password_dialog.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Opens a Profile sheet that can use the page's [ProfileCubit].
Future<void> showProfileSheet(BuildContext context, Widget sheet) {
  final cubit = context.read<ProfileCubit>();
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: secondary,
    isScrollControlled: true,
    useSafeArea: true,
    // a drag would close it in the middle of saving; back and a tap outside
    // still close it
    enableDrag: false,
    builder: (_) => BlocProvider.value(value: cubit, child: sheet),
  );
}

/// The padding, scrolling and heading every Profile sheet has.
class ProfileSheetBody extends StatelessWidget {
  final String title;
  final String? text;
  final List<Widget> children;

  const ProfileSheetBody({
    super.key,
    required this.title,
    this.text,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final isBusy = context.watch<ProfileCubit>().state;
    return PopScope(
      canPop: !isBusy,
      // outside the scroll view, so it gets shorter and brings the field being
      // typed in above the keyboard
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: isBusy ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: textSecondary),
                  ),
                ],
              ),
              if (text != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(text!, style: Theme.of(context).textTheme.bodyMedium),
              ],
              const SizedBox(height: AppSpacing.md),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// A sheet with fields and one button. It saves, asks for the password when
/// Firebase wants a recent sign-in, then saves again by itself.
class ProfileFormSheet extends StatefulWidget {
  final String title;
  final String? text;

  /// Builds the fields. The last one calls [save] from the keyboard.
  final List<Widget> Function(VoidCallback save) fields;
  final String buttonLabel;
  final Future<ProfileResult> Function() onSave;

  /// Read after saving, so it can include what was typed.
  final String Function() doneMessage;

  const ProfileFormSheet({
    super.key,
    required this.title,
    this.text,
    required this.fields,
    required this.buttonLabel,
    required this.onSave,
    required this.doneMessage,
  });

  @override
  State<ProfileFormSheet> createState() => _ProfileFormSheetState();
}

class _ProfileFormSheetState extends State<ProfileFormSheet> {
  final _formKey = GlobalKey<FormState>();
  String? _error;

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    var result = await widget.onSave();
    if (result is ProfileNeedsPassword) {
      if (!mounted) return;
      if (!await showConfirmPasswordDialog(context)) return;
      result = await widget.onSave();
    }
    if (!mounted) return;

    switch (result) {
      case ProfileDone():
        final messenger = ScaffoldMessenger.of(context);
        final message = widget.doneMessage();
        Navigator.pop(context);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      case ProfileFailed(:final message):
        setState(() => _error = message);
      case ProfileIgnored() || ProfileNeedsPassword():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = context.watch<ProfileCubit>().state;
    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: ProfileSheetBody(
          title: widget.title,
          text: widget.text,
          children: [
            ...widget.fields(_save),
            if (_error != null) ProfileError(_error!),
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton(
              onPressed: isBusy ? null : _save,
              child: isBusy
                  ? const ButtonSpinner()
                  : Text(widget.buttonLabel, textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileError extends StatelessWidget {
  final String message;

  const ProfileError(this.message, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.sm),
    child: Semantics(
      liveRegion: true,
      child: Text(message, style: const TextStyle(color: error)),
    ),
  );
}

class ButtonSpinner extends StatelessWidget {
  const ButtonSpinner({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 20,
    width: 20,
    child: CircularProgressIndicator(
      strokeWidth: 2,
      semanticsLabel: 'Please wait',
    ),
  );
}
