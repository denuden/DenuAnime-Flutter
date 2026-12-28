import 'package:denuanime/features/auth/domain/entities/app_user_model.dart';
import 'package:denuanime/features/main/presentation/common/user_avatar.dart';
import 'package:denuanime/features/profile/domain/cubits/profile_cubit.dart';
import 'package:denuanime/features/profile/presentation/common/profile_form_sheet.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

class EditProfileSheet extends StatefulWidget {
  final AppUserModel user;

  const EditProfileSheet({super.key, required this.user});

  @override
  State<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<EditProfileSheet> {
  final _picker = ImagePicker();
  late final _name = TextEditingController(text: widget.user.name);
  String? _pickedPhoto;
  String? _photoError;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  // The gallery needs no permission: the phone's own picker hands over only
  // the chosen photo.
  Future<void> _pick(ImageSource source) async {
    setState(() => _photoError = null);
    try {
      final photo = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (photo == null || !mounted) return;
      setState(() => _pickedPhoto = photo.path);
    } on PlatformException catch (e) {
      if (!mounted) return;
      // in the sheet: a snackbar would be hidden behind it
      setState(
        () => _photoError = e.code.startsWith('camera_access')
            ? 'Allow the camera in Settings to take a photo.'
            : "Couldn't use that photo. Try another one.",
      );
    }
  }

  @override
  Widget build(BuildContext context) => ProfileFormSheet(
    title: 'Edit profile',
    buttonLabel: 'Save changes',
    onSave: () => context.read<ProfileCubit>().updateProfile(
      name: _name.text,
      pickedPhoto: _pickedPhoto,
    ),
    doneMessage: () => 'Profile updated',
    fields: (save) => [
      Center(
        child: UserAvatar(
          name: _name.text,
          photo: _pickedPhoto ?? widget.user.photo,
          size: 96,
        ),
      ),
      Wrap(
        alignment: WrapAlignment.center,
        children: [
          TextButton.icon(
            onPressed: () => _pick(ImageSource.gallery),
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Choose photo'),
          ),
          if (_picker.supportsImageSource(ImageSource.camera))
            TextButton.icon(
              onPressed: () => _pick(ImageSource.camera),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Take photo'),
            ),
        ],
      ),
      if (_photoError != null) ProfileError(_photoError!),
      const SizedBox(height: AppSpacing.md),
      TextFormField(
        controller: _name,
        maxLength: 50,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.nickname],
        onFieldSubmitted: (_) => save(),
        decoration: const InputDecoration(labelText: 'Nickname'),
        validator: (value) =>
            (value ?? '').trim().isEmpty ? 'Please enter your name.' : null,
      ),
    ],
  );
}
