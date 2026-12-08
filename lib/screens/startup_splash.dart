import 'dart:async' show unawaited;

import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/screens/welcome.dart';
import 'package:material_ui/material_ui.dart';

class StartupSplash extends StatefulWidget {
  const StartupSplash({super.key, required this.startupFuture});

  final Future<List<void>> startupFuture;

  @override
  State<StartupSplash> createState() => _StartupSplashState();
}

class _StartupSplashState extends State<StartupSplash> {
  bool _isLeaving = false;

  @override
  void initState() {
    super.initState();
    unawaited(_transitionToWelcome());
  }

  Future<void> _transitionToWelcome() async {
    await widget.startupFuture;
    if (!mounted) return;

    setState(() => _isLeaving = true);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;

    Navigator.of(context).pushReplacement<void, void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 550),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const WelcomePage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final transition = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.035),
              end: Offset.zero,
            ).animate(transition),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _StartupLogo(isLeaving: _isLeaving);
  }
}

class _StartupLogo extends StatelessWidget {
  const _StartupLogo({required this.isLeaving});

  final bool isLeaving;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeIn,
          opacity: isLeaving ? 0 : 1,
          child: Image.asset(
            'assets/image/logo_caloreat.png',
            width: 200,
            height: 200,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}
