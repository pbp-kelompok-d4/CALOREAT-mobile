import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/screens/auth.dart';
import 'package:caloreat_mobile/screens/profile.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:caloreat_mobile/widgets/theme_mode_button.dart';
import 'package:caloreat_mobile/widgets/user_avatar.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class AppBars extends StatelessWidget implements PreferredSizeWidget {
  final bool showProfileButton;

  const AppBars({super.key, this.showProfileButton = true});

  @override
  Size get preferredSize => const Size.fromHeight(80);

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();

    return AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: 80,
      leadingWidth: 64,
      leading: Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Transform.scale(
          scale: 0.72,
          child: const ThemeModeButton(),
        ),
      ),
      centerTitle: true,
      title: Transform.translate(
        offset: const Offset(0, 1),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/image/logo_caloreat.png',
              height: 48,
              width: 48,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 8),
            Text(
              'caloreat',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: 26,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),

      actions: [
        if (showProfileButton)
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Tooltip(
              message: auth.isLoggedIn ? 'Profile' : 'Log in',
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  HapticFeedback.mediumImpact();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => auth.isLoggedIn
                          ? const ProfilePage()
                          : const AuthPage(),
                    ),
                  );
                },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  child: Center(
                    child: auth.isLoggedIn
                        ? UserAvatar(user: auth.user)
                        : CircleAvatar(
                            radius: 20,
                            backgroundColor: Color(0xFFEFB60A),
                            child: Icon(
                              Icons.person,
                              color: AppColors.primaryDark,
                              size: 24,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
      ],
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    );
  }
}
