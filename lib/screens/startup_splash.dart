import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/screens/welcome.dart';
import 'package:material_ui/material_ui.dart';

class StartupSplash extends StatelessWidget {
  const StartupSplash({super.key, required this.startupFuture});

  final Future<List<void>> startupFuture;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<void>>(
      future: startupFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          return const WelcomePage();
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          body: Center(
            child: Image.asset(
              'assets/image/logo_caloreat.png',
              width: 200,
              height: 200,
              fit: BoxFit.contain,
            ),
          ),
        );
      },
    );
  }
}
