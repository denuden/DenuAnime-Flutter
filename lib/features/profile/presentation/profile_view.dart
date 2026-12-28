import 'package:denuanime/features/auth/domain/cubits/auth_cubit.dart';
import 'package:denuanime/features/auth/domain/entities/app_user_model.dart';
import 'package:denuanime/features/common/presentation/legal_links.dart';
import 'package:denuanime/features/main/presentation/common/drawer_home.dart';
import 'package:denuanime/features/main/presentation/common/user_avatar.dart';
import 'package:denuanime/features/profile/domain/cubits/profile_cubit.dart';
import 'package:denuanime/features/profile/domain/repositories/profile_repo.dart';
import 'package:denuanime/features/profile/presentation/common/delete_account_sheet.dart';
import 'package:denuanime/features/profile/presentation/common/edit_profile_sheet.dart';
import 'package:denuanime/features/profile/presentation/common/profile_form_sheet.dart';
import 'package:denuanime/features/profile/presentation/common/update_email_sheet.dart';
import 'package:denuanime/features/profile/presentation/common/update_password_sheet.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    // refreshes right when the page opens, not when a button first needs it
    lazy: false,
    create: (context) =>
        ProfileCubit(profileRepo: context.read<ProfileRepo>())..refresh(),
    child: const _ProfilePage(),
  );
}

class _ProfilePage extends StatelessWidget {
  const _ProfilePage();

  Future<void> _sendVerification(BuildContext context, String email) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await context.read<ProfileCubit>().sendVerificationEmail();
    final message = switch (result) {
      ProfileDone() =>
        'We sent a link to $email. Open it to verify. Look in spam too.',
      ProfileFailed(:final message) => message,
      ProfileIgnored() || ProfileNeedsPassword() => null,
    };
    if (message == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthCubit cubit) => cubit.state.user);
    // signing out closes this page a moment later
    if (user == null) return const Scaffold();

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                _Header(user: user),
                const SizedBox(height: AppSpacing.lg),
                if (!user.isEmailVerified && user.email != null)
                  _VerifyEmailCard(
                    email: user.email!,
                    onSend: () => _sendVerification(context, user.email!),
                  ),
                const _SectionTitle('Account'),
                _Rows([
                  _Row(
                    icon: Icons.edit_outlined,
                    label: 'Edit profile',
                    onTap: () =>
                        showProfileSheet(context, EditProfileSheet(user: user)),
                  ),
                  if (user.hasPassword) ...[
                    _Row(
                      icon: Icons.lock_outline,
                      label: 'Update password',
                      onTap: () => showProfileSheet(
                        context,
                        const UpdatePasswordSheet(),
                      ),
                    ),
                    _Row(
                      icon: Icons.mail_outline,
                      label: 'Update email',
                      onTap: () => showProfileSheet(
                        context,
                        UpdateEmailSheet(currentEmail: user.email ?? ''),
                      ),
                    ),
                  ],
                  _Row(
                    icon: Icons.logout,
                    label: 'Sign out',
                    onTap: () async {
                      final auth = context.read<AuthCubit>();
                      if (await confirmSignOut(context)) await auth.signOut();
                    },
                  ),
                  _Row(
                    icon: Icons.delete_outline,
                    label: 'Delete account',
                    color: error,
                    onTap: () => showProfileSheet(
                      context,
                      DeleteAccountSheet(user: user),
                    ),
                  ),
                ]),
                const _SectionTitle('About'),
                _Rows([
                  _Row(
                    icon: Icons.privacy_tip_outlined,
                    label: 'Privacy Policy',
                    onTap: () => openLegalPage(context, privacyPolicyUrl),
                  ),
                  _Row(
                    icon: Icons.description_outlined,
                    label: 'Terms',
                    onTap: () => openLegalPage(context, termsUrl),
                  ),
                ]),
                const SizedBox(height: AppSpacing.md),
                const FanAppNotice(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final AppUserModel user;

  const _Header({required this.user});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = user.name ?? '';
    return Column(
      children: [
        UserAvatar(name: name, photo: user.photo, size: 96),
        const SizedBox(height: AppSpacing.md),
        Text(
          name.isEmpty ? 'No display name' : name,
          style: text.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          user.email ?? '',
          style: text.bodyMedium,
          textAlign: TextAlign.center,
        ),
        if (user.isEmailVerified) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.verified, color: success, size: 18),
              const SizedBox(width: AppSpacing.xs),
              Flexible(child: Text('Email verified', style: text.bodySmall)),
            ],
          ),
        ],
      ],
    );
  }
}

class _VerifyEmailCard extends StatelessWidget {
  final String email;
  final VoidCallback onSend;

  const _VerifyEmailCard({required this.email, required this.onSend});

  @override
  Widget build(BuildContext context) {
    final isBusy = context.watch<ProfileCubit>().state;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Verify your email',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              "We'll send a link to $email.",
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              onPressed: isBusy ? null : onSend,
              child: isBusy ? const ButtonSpinner() : const Text('Send link'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.xs,
      AppSpacing.lg,
      AppSpacing.xs,
      AppSpacing.sm,
    ),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    ),
  );
}

class _Rows extends StatelessWidget {
  final List<Widget> rows;

  const _Rows(this.rows);

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: Column(children: rows),
  );
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  const _Row({
    required this.icon,
    required this.label,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon, color: color ?? primary),
    title: Text(label, style: TextStyle(color: color)),
    trailing: const Icon(Icons.chevron_right, color: textHint),
    onTap: onTap,
  );
}
