import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/screens/home/home_guest.dart';
import 'package:caloreat_mobile/screens/home/home_user.dart';
import 'package:caloreat_mobile/widgets/auth/auth_brand_header.dart';
import 'package:caloreat_mobile/widgets/auth/auth_hero_card.dart';
import 'package:caloreat_mobile/widgets/auth/auth_mode_toggle.dart';
import 'package:caloreat_mobile/widgets/auth/login_form.dart';
import 'package:caloreat_mobile/widgets/auth/signup_form.dart';
import 'package:material_ui/material_ui.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, this.initialIsLogin = true});

  final bool initialIsLogin;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  late bool _isLogin = widget.initialIsLogin;

  /// After a successful log in / sign up: go to Home and clear the stack.
  void _enterApp() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const MyHomePageUser()),
      (_) => false,
    );
  }

  /// Guests can browse Home, Catalog, Portion and Reviews
  void _continueAsGuest() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const MyHomePageGuest()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AuthBrandHeader(),
                  const SizedBox(height: 20),
                  AuthHeroCard(
                    badge: _isLogin
                        ? '4,690+ ID & global foods'
                        : 'Personalised BMR & TDEE',
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: AppColors.border),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0D000000),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isLogin ? 'Welcome back' : 'Create account',
                          style: textTheme.titleLarge?.copyWith(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _isLogin
                              ? 'Log in to keep tracking your daily meals.'
                              : 'Takes less than a minute to personalise.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        AuthModeToggle(
                          isLogin: _isLogin,
                          onChanged: (value) =>
                              setState(() => _isLogin = value),
                        ),
                        const SizedBox(height: 20),
                        if (_isLogin)
                          LoginForm(
                            onSuccess: _enterApp,
                            onGuest: _continueAsGuest,
                          )
                        else
                          SignUpForm(onSuccess: _enterApp),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
