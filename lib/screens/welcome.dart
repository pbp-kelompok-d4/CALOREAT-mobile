import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/screens/auth.dart';
import 'package:material_ui/material_ui.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  void _start(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const AuthPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
              child: Column(
                children: [
                  Row(
                    children: [
                      Image.asset(
                        'assets/image/logo_caloreat.png',
                        width: 44,
                        height: 44,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'caloreat',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(child: _WelcomeIllustration()),
                  const SizedBox(height: 20),
                  Text(
                    'Eat well, feel well.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.7,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Build healthy habits one meal at a time. Track your nutrition and find a balance that works for you.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: FilledButton(
                      onPressed: () => _start(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.textPrimary,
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
                ],
              ),
            ),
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
              alignment: Alignment.center,
              children: [
                Container(
                  width: size * .91,
                  height: size * .91,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(size * .34),
                  ),
                ),
                Positioned(
                  top: size * .07,
                  right: size * .08,
                  child: _foodBubble(
                    Icons.eco_rounded,
                    AppColors.success,
                    AppColors.successSoft,
                    size * .19,
                  ),
                ),
                Positioned(
                  bottom: size * .1,
                  left: size * .02,
                  child: _foodBubble(
                    Icons.grain_rounded,
                    AppColors.primaryDark,
                    AppColors.surface,
                    size * .2,
                  ),
                ),
                Positioned(
                  bottom: size * .12,
                  right: size * .03,
                  child: _foodBubble(
                    Icons.restaurant_rounded,
                    AppColors.protein,
                    const Color(0xFFFFEEEA),
                    size * .18,
                  ),
                ),
                Container(
                  width: size * .61,
                  height: size * .61,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border, width: 5),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 24,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  padding: EdgeInsets.all(size * .045),
                  child: Image.asset('assets/image/logo_caloreat.png'),
                ),
                Positioned(
                  top: size * .2,
                  left: size * .05,
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.primary,
                    size: size * .11,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _foodBubble(
    IconData icon,
    Color foreground,
    Color background,
    double size,
  ) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Icon(icon, color: foreground, size: size * .5),
    );
  }
}
