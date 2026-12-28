import 'package:denuanime/features/auth/domain/entities/auth_failure.dart';
import 'package:denuanime/features/profile/domain/repositories/profile_repo.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// How a Profile action ended.
sealed class ProfileResult {
  const ProfileResult();
}

class ProfileDone extends ProfileResult {
  const ProfileDone();
}

/// Nothing happened: another action was running, or a picker was closed.
class ProfileIgnored extends ProfileResult {
  const ProfileIgnored();
}

/// Firebase wants a recent sign-in first.
class ProfileNeedsPassword extends ProfileResult {
  const ProfileNeedsPassword();
}

class ProfileFailed extends ProfileResult {
  final String message;
  const ProfileFailed(this.message);
}

/// The state is true while an action runs. The user's details come from
/// AuthCubit, which hears every change through the auth stream.
class ProfileCubit extends Cubit<bool> {
  final ProfileRepo profileRepo;

  ProfileCubit({required this.profileRepo}) : super(false);

  // Quiet: with no internet the details already on screen are fine.
  Future<void> refresh() async {
    try {
      await profileRepo.refresh();
    } on AuthFailure {
      return;
    }
  }

  Future<ProfileResult> updateProfile({
    required String name,
    String? pickedPhoto,
  }) => _run(
    () => profileRepo.updateProfile(name: name, pickedPhoto: pickedPhoto),
  );

  Future<ProfileResult> sendVerificationEmail() =>
      _run(profileRepo.sendVerificationEmail);

  Future<ProfileResult> updateEmail(String email) =>
      _run(() => profileRepo.updateEmail(email));

  Future<ProfileResult> updatePassword(String password) =>
      _run(() => profileRepo.updatePassword(password));

  Future<ProfileResult> reauthenticate(String password) =>
      _run(() => profileRepo.reauthenticate(password));

  Future<ProfileResult> deleteAccount({String? password}) async {
    var isDeleted = false;
    final result = await _run(() async {
      isDeleted = await profileRepo.deleteAccount(password: password);
    });
    return result is ProfileDone && !isDeleted
        ? const ProfileIgnored()
        : result;
  }

  Future<ProfileResult> _run(Future<void> Function() action) async {
    if (state) return const ProfileIgnored();
    emit(true);
    try {
      await action();
      return const ProfileDone();
    } on AuthFailure catch (e) {
      return e.code == 'requires-recent-login'
          ? const ProfileNeedsPassword()
          : ProfileFailed(e.message);
    } finally {
      // the page is gone after deleting the account
      if (!isClosed) emit(false);
    }
  }
}
