import 'package:caloreat_mobile/screens/home.dart';
import 'package:caloreat_mobile/services/api_client.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:caloreat_mobile/services/auth_state.dart';

class AppColors {
  static const Color background = Color(0xFFFAF9F6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF3F1EC);
  static const Color primary = Color(0xFFF2B705);
  static const Color primarySoft = Color(0xFFFFF3C4);
  static const Color textPrimary = Color(0xFF161511);
  static const Color textSecondary = Color(0xFF6B665C);
  static const Color border = Color(0xFFE6E3DA);
  static const Color success = Color(0xFF169C5E);
  static const Color danger = Color(0xFFDC2626);
}

void main() {
  runApp(MyApp(apiClient: ApiClient()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.apiClient});

  final ApiClient apiClient;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: apiClient),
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
        home: const MyHomePage(),
      ),
    );
  }
}
