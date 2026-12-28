import 'package:denuanime/features/auth/domain/entities/app_user_model.dart';
import 'package:denuanime/features/profile/data/profile_photo_store.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<AppUserModel> toAppUser(User user, ProfilePhotoStore photos) async {
  final providers = user.providerData.map((info) => info.providerId);
  return AppUserModel(
    uid: user.uid,
    email: user.email,
    name: user.displayName,
    photo: await _photoOf(user, photos),
    isEmailVerified: user.emailVerified,
    hasPassword: providers.contains(EmailAuthProvider.PROVIDER_ID),
  );
}

// A photo chosen on another phone isn't here, and an email account that Google
// was added to later can have none of its own: use the Google entry's photo.
Future<String?> _photoOf(User user, ProfilePhotoStore photos) async {
  final own = user.photoURL;
  if (ProfilePhotoStore.isReference(own)) {
    final path = await photos.pathOf(own!);
    if (path != null) return path;
  } else if (own != null && own.isNotEmpty) {
    return own;
  }
  for (final info in user.providerData) {
    if (info.providerId == GoogleAuthProvider.PROVIDER_ID) return info.photoURL;
  }
  return null;
}
