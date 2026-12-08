import 'package:caloreat_mobile/hive/hive_registrar.g.dart';
import 'package:caloreat_mobile/models/review.dart';
import 'package:caloreat_mobile/services/api_client.dart';
import 'package:caloreat_mobile/services/calorie_api_client.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:caloreat_mobile/screens/startup_splash.dart';

class AppColors {
  static const Color background = Color(0xFFFAF9F6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF3F1EC);
  static const Color primary = Color(0xFFF2B705);
  static const Color primarySoft = Color(0xFFFFF3C4);
  static const Color primaryDark = Color(0xFF7A5800);
  static const Color textPrimary = Color(0xFF161511);
  static const Color textSecondary = Color(0xFF6B665C);
  static const Color border = Color(0xFFE6E3DA);
  static const Color success = Color(0xFF169C5E);
  static const Color successSoft = Color(0xFFECF9F2);
  static const Color successBorder = Color(0xFFD8EBE0);
  static const Color successDark = Color(0xFF117A49);
  static const Color protein = Color(0xFFE55B3C);
  static const Color proteinDark = Color(0xFFB33B20);
  static const Color fat = Color(0xFF3B82F6);
  static const Color onHeroMuted = Color(0xFF9B9589);
  static const Color heroTrack = Color(0xFF33302A);
  static const Color heroDivider = Color(0xFF2B2823);
  static const Color onTrackBg = Color(0xFF133324);
  static const Color onTrackText = Color(0xFF34D399);
  static const Color overGoalBg = Color(0xFF361313);
  static const Color overGoalText = Color(0xFFF87171);
  static const Color danger = Color(0xFFDC2626);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final initialization = _initializeLocalStorage();
  final startupFuture = Future.wait<void>([
    initialization,
    Future<void>.delayed(const Duration(milliseconds: 2500)),
  ]);

  runApp(MyApp(apiClient: ApiClient(), startupFuture: startupFuture));
}

Future<void> _initializeLocalStorage() async {
  try {
    await Hive.initFlutter();
    Hive.registerAdapters();
    try {
      await Hive.openBox<Review>('reviewBox');
    } catch (_) {
      await Hive.deleteBoxFromDisk('reviewBox');
      await Hive.openBox<Review>('reviewBox');
    }
  } catch (e) {
    debugPrint('Hive init failed, continuing without offline cache: $e');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.apiClient,
    required this.startupFuture,
  });

  final ApiClient apiClient;
  final Future<List<void>> startupFuture;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: apiClient),
        Provider(create: (_) => CalorieApiClient()),
        ChangeNotifierProvider(create: (_) => AuthState(apiClient)),
      ],
      child: MaterialApp(
        title: 'CALOREAT',
        theme: ThemeData(
          scaffoldBackgroundColor: AppColors.background,
          colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary)
              .copyWith(
                primary: AppColors.primary,
                onPrimary: AppColors.textPrimary,
                primaryContainer: AppColors.primarySoft,
                surface: AppColors.surface,
                onSurface: AppColors.textPrimary,
                outline: AppColors.border,
                error: AppColors.danger,
              ),
          useMaterial3: true,
          fontFamily: GoogleFonts.outfit().fontFamily,
          textTheme: const TextTheme(
            titleLarge: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
            ),
            bodyMedium: TextStyle(color: AppColors.textPrimary),
            bodySmall: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        home: StartupSplash(startupFuture: startupFuture),
      ),
    );
  }
}
