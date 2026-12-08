import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/screens/auth.dart';
import 'package:caloreat_mobile/widgets/theme_mode_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  void _start(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const AuthPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppThemeController>();
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            children: [
              const Positioned(top: 8, left: 8, child: ThemeModeButton()),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: constraints.maxHeight * .54,
                child: ClipPath(
                  clipper: _RollingFloorClipper(),
                  child: const ColoredBox(color: AppColors.primary),
                ),
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 10, 24, 40),
                    child: Column(
                      children: [
                        Expanded(child: _WelcomeIllustration()),
                        const SizedBox(height: 8),
                        Text(
                          'Eat well, feel well.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.7,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 400),
                            child: Text(
                              'Build healthy habits one meal at a time. Track your nutrition and find a balance that works for you.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    color: AppColors.textPrimary,
                                    height: 1.4,
                                  ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        FractionallySizedBox(
                          widthFactor: .82,
                          child: SizedBox(
                            height: 56,
                            child: FilledButton(
                              onPressed: () => _start(context),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.surface,
                                foregroundColor: AppColors.primaryDark,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              child: const Text('Start now'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeIllustration extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest.shortestSide.clamp(220.0, 390.0);
        return Center(
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              children: [
                Positioned(
                  left: size * .16,
                  right: size * .16,
                  bottom: size * .045,
                  height: size * .1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0x22452F14),
                      borderRadius: BorderRadius.all(
                        Radius.elliptical(size, size * .12),
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x35452F14),
                          blurRadius: 16,
                          spreadRadius: 2,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(size * .05),
                  child: Image.asset(
                    'assets/image/welcome_meal.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RollingFloorClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(0, size.height * .22)
      ..cubicTo(
        size.width * .14,
        size.height * .14,
        size.width * .15,
        size.height * .015,
        size.width * .34,
        size.height * .015,
      )
      ..cubicTo(
        size.width * .53,
        size.height * .01,
        size.width * .57,
        size.height * .06,
        size.width * .74,
        size.height * .06,
      )
      ..cubicTo(
        size.width * .87,
        size.height * .06,
        size.width * .92,
        size.height * .015,
        size.width,
        size.height * .01,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
