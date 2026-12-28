import 'package:denuanime/features/profile/domain/cubits/profile_cubit.dart';
import 'package:denuanime/features/profile/presentation/common/profile_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class UpdateEmailSheet extends StatefulWidget {
  final String currentEmail;

  const UpdateEmailSheet({super.key, required this.currentEmail});

  @override
  State<UpdateEmailSheet> createState() => _UpdateEmailSheetState();
}

class _UpdateEmailSheetState extends State<UpdateEmailSheet> {
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProfileFormSheet(
    title: 'Update email',
    text:
        "Enter your new email. We'll send a link there, and your email changes once you open it.",
    buttonLabel: 'Send link',
    onSave: () => context.read<ProfileCubit>().updateEmail(_email.text),
    doneMessage: () =>
        'Check ${_email.text.trim()} and open the link to finish. Look in spam too.',
    fields: (save) => [
      TextFormField(
        controller: _email,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.email],
        onFieldSubmitted: (_) => save(),
        autocorrect: false,
        decoration: const InputDecoration(labelText: 'New email'),
        validator: (value) {
          final email = (value ?? '').trim();
          if (email.isEmpty) return 'Please enter your new email.';
          if (!email.contains('@') || !email.contains('.')) {
            return "That email address doesn't look right.";
          }
          return email.toLowerCase() == widget.currentEmail.toLowerCase()
              ? "That's already your email."
              : null;
        },
      ),
    ],
  );
}
