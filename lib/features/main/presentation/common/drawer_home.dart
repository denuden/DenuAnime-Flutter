import 'package:denuanime/features/auth/presentation/common/background_glow.dart';
import 'package:denuanime/features/common/presentation/legal_links.dart';
import 'package:denuanime/features/main/presentation/common/user_avatar.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class HomeDrawer extends StatelessWidget {
  final int selected;
  final String name;
  final String email;
  final String? photo;
  final void Function(int) onSelect;
  final void Function() onSignOut;

  /// Null for guests, who have no profile.
  final VoidCallback? onOpenProfile;

  /// Set for guests: replaces the sign-out button with a sign-in one.
  final VoidCallback? onSignIn;

  const HomeDrawer({
    super.key,
    required this.selected,
    required this.name,
    required this.email,
    this.photo,
    required this.onSelect,
    required this.onSignOut,
    this.onSignIn,
    this.onOpenProfile,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned(
            top: -70,
            right: -50,
            child: BackgroundGlow(color: primaryGlow, size: 170),
          ),
          const Positioned(
            bottom: -50,
            left: -80,
            child: BackgroundGlow(color: primarySoft, size: 170),
          ),
          const Positioned(
            bottom: 140,
            left: 0,
            child: BackgroundGlow(color: primaryDeep, size: 70),
          ),
          // scrolls on short screens/landscape, still pins the user card to the bottom
          SafeArea(
            top: false,
            right: false,
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        //* HEADER
                        DrawerHeader(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: primary, width: 2),
                                  image: const DecorationImage(
                                    image: AssetImage(
                                      'assets/splash_logo_only.png',
                                    ),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),

                              const SizedBox(width: 16),
                              // the header's height is fixed, so large text shrinks to fit
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "DenuAnime",
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleMedium,
                                      ),
                                      Text(
                                        "Anime companion app",
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        //* NAVIGATION
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Column(
                            mainAxisSize: MainAxisSize.max,
                            children: [
                              ListTile(
                                title: const _MenuTitle("Home"),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadiusGeometry.circular(
                                    8,
                                  ),
                                ),
                                onTap: () => onSelect(0),
                                selected: selected == 0,
                                selectedTileColor: primary,
                                selectedColor: inversePrimary,
                                leading: const Icon(Icons.home_filled),
                              ),
                              ListTile(
                                title: const _MenuTitle("Favorites"),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadiusGeometry.circular(
                                    8,
                                  ),
                                ),
                                onTap: () => onSelect(1),
                                selected: selected == 1,
                                selectedTileColor: primary,
                                selectedColor: inversePrimary,
                                leading: const Icon(Icons.favorite),
                              ),
                              ListTile(
                                title: const _MenuTitle("Recents"),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadiusGeometry.circular(
                                    8,
                                  ),
                                ),
                                onTap: () => onSelect(2),
                                selected: selected == 2,
                                selectedTileColor: primary,
                                selectedColor: inversePrimary,
                                leading: const Icon(Icons.history),
                              ),
                            ],
                          ),
                        ),

                        const Spacer(),

                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            color: Colors.white.withValues(alpha: .05),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .08),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Semantics(
                                  button: onOpenProfile != null,
                                  hint: onOpenProfile == null
                                      ? null
                                      : 'Opens your profile',
                                  child: InkWell(
                                    onTap: onOpenProfile,
                                    borderRadius: BorderRadius.circular(12),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minHeight: 48,
                                      ),
                                      child: Row(
                                        children: [
                                          UserAvatar(name: name, photo: photo),

                                          const SizedBox(width: 16),
                                          //*names
                                          Expanded(
                                            child: _UserNames(
                                              name: name,
                                              email: email,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              //* signout button
                              if (onSignIn != null)
                                IconButton(
                                  tooltip: 'Sign in',
                                  onPressed: onSignIn,
                                  icon: const Icon(Icons.login, color: white),
                                )
                              else
                                IconButton(
                                  tooltip: 'Sign out',
                                  onPressed: () async {
                                    if (await confirmSignOut(context)) {
                                      onSignOut();
                                    }
                                  },
                                  icon: SvgPicture.asset(
                                    'assets/icons/ic_signout.svg',
                                    colorFilter: const ColorFilter.mode(
                                      white,
                                      BlendMode.srcIn,
                                    ),
                                    height: 24,
                                    width: 24,
                                  ),
                                ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 8),
                        const LegalLinks(),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          child: FanAppNotice(),
                        ),

                        // clear of the system navigation bar
                        SizedBox(
                          height: 16 + MediaQuery.paddingOf(context).bottom,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UserNames extends StatelessWidget {
  final String name;
  final String email;

  const _UserNames({required this.name, required this.email});

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        name,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(fontSize: 14),
      ),
      Text(
        email,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ],
  );
}

/// Shared by the drawer and Profile. Returns true when the user agreed.
Future<bool> confirmSignOut(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: secondary,
      title: const Text('Sign out?'),
      content: const Text('You can sign back in anytime.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Sign out'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Very large text shrinks instead of breaking the word.
class _MenuTitle extends StatelessWidget {
  final String text;

  const _MenuTitle(this.text);

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(text),
  );
}
