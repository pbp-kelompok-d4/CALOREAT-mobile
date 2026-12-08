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
  static bool darkMode = false;

  static const Color _lightBackground = Color(0xFFFAF9F6);
  static const Color _darkBackground = Color(0xFF12110F);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _darkSurface = Color(0xFF1E1D1A);
  static const Color _lightSurfaceSubtle = Color(0xFFF3F1EC);
  static const Color _darkSurfaceSubtle = Color(0xFF2A2823);
  static const Color _lightTextPrimary = Color(0xFF161511);
  static const Color _darkTextPrimary = Color(0xFFF4F1E8);
  static const Color _lightTextSecondary = Color(0xFF6B665C);
  static const Color _darkTextSecondary = Color(0xFFB7B1A3);
  static const Color _lightBorder = Color(0xFFE6E3DA);
  static const Color _darkBorder = Color(0xFF3B3933);
  static const Color _lightPrimarySoft = Color(0xFFFFF3C4);
  static const Color _darkPrimarySoft = Color(0xFF3A3013);
  static const Color _lightPrimaryDark = Color(0xFF7A5800);
  static const Color _darkPrimaryDark = Color(0xFFFFD34D);
  static const Color _lightSuccessSoft = Color(0xFFECF9F2);
  static const Color _darkSuccessSoft = Color(0xFF163528);
  static const Color _lightSuccessBorder = Color(0xFFD8EBE0);
  static const Color _darkSuccessBorder = Color(0xFF27543C);
  static const Color _lightSuccessDark = Color(0xFF117A49);
  static const Color _darkSuccessDark = Color(0xFF6ED59B);
  static const Color _lightDanger = Color(0xFFDC2626);
  static const Color _darkDanger = Color(0xFFFF7777);
  static const Color _lightDangerSoft = Color(0xFFFFEFED);
  static const Color _darkDangerSoft = Color(0xFF3A1E1B);

  static Color get background => darkMode ? _darkBackground : _lightBackground;
  static Color get surface => darkMode ? _darkSurface : _lightSurface;
  static Color get surfaceSubtle =>
      darkMode ? _darkSurfaceSubtle : _lightSurfaceSubtle;
  static const Color primary = Color(0xFFF2B705);
  static Color get primarySoft =>
      darkMode ? _darkPrimarySoft : _lightPrimarySoft;
  static Color get primaryDark =>
      darkMode ? _darkPrimaryDark : _lightPrimaryDark;
  static Color get textPrimary =>
      darkMode ? _darkTextPrimary : _lightTextPrimary;
  static Color get textSecondary =>
      darkMode ? _darkTextSecondary : _lightTextSecondary;
  static Color get border => darkMode ? _darkBorder : _lightBorder;
  static const Color success = Color(0xFF169C5E);
  static Color get successSoft =>
      darkMode ? _darkSuccessSoft : _lightSuccessSoft;
  static Color get successBorder =>
      darkMode ? _darkSuccessBorder : _lightSuccessBorder;
  static Color get successDark =>
      darkMode ? _darkSuccessDark : _lightSuccessDark;
  static const Color protein = Color(0xFFE55B3C);
  static const Color proteinDark = Color(0xFFB33B20);
  static const Color fat = Color(0xFF3B82F6);
  static Color get onHeroMuted =>
      darkMode ? const Color(0xFF756B54) : const Color(0xFF9B9589);
  static Color get heroSurface =>
      darkMode ? const Color(0xFFE0DBCF) : const Color(0xFF211F1A);
  static Color get heroTextPrimary =>
      darkMode ? const Color(0xFF211F1A) : Colors.white;
  static const Color heroTrack = Color(0xFF33302A);
  static Color get heroDivider =>
      darkMode ? _lightBorder : const Color(0xFF2B2823);
  static const Color onTrackBg = Color(0xFF133324);
  static const Color onTrackText = Color(0xFF34D399);
  static const Color overGoalBg = Color(0xFF361313);
  static const Color overGoalText = Color(0xFFF87171);
  static Color get danger => darkMode ? _darkDanger : _lightDanger;
  static Color get dangerSoft => darkMode ? _darkDangerSoft : _lightDangerSoft;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final initialization = _initializeLocalStorage();
  final startupFuture = Future.wait<void>([
    initialization,
    Future<void>.delayed(const Duration(milliseconds: 2500)),
  ]);

  runApp(
    MyApp(
      apiClient: ApiClient(),
      startupFuture: startupFuture,
      storageReady: initialization,
    ),
  );
}

Future<void> _initializeLocalStorage() async {
  try {
    await Hive.initFlutter();
    Hive.registerAdapters();
    try {
      await Hive.openBox<dynamic>('settingsBox');
    } catch (e) {
      debugPrint('Settings storage unavailable: $e');
    }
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
    required this.storageReady,
  });

  final ApiClient apiClient;
  final Future<List<void>> startupFuture;
  final Future<void> storageReady;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: apiClient),
        Provider(create: (_) => CalorieApiClient()),
        ChangeNotifierProvider(create: (_) => AuthState(apiClient)),
        ChangeNotifierProvider(
          create: (_) => AppThemeController(storageReady)..load(),
        ),
      ],
      child: Consumer<AppThemeController>(
        builder: (context, appTheme, _) {
          AppColors.darkMode = appTheme.isDarkMode;
          return MaterialApp(
            title: 'CALOREAT',
            theme: _lightTheme,
            darkTheme: _darkTheme,
            themeMode: appTheme.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            themeAnimationDuration: const Duration(milliseconds: 120),
            home: StartupSplash(startupFuture: startupFuture),
          );
        },
      ),
    );
  }
}

final ThemeData _lightTheme = _buildTheme(dark: false);
final ThemeData _darkTheme = _buildTheme(dark: true);

ThemeData _buildTheme({required bool dark}) {
  final background = dark
      ? AppColors._darkBackground
      : AppColors._lightBackground;
  final surface = dark ? AppColors._darkSurface : AppColors._lightSurface;
  final textPrimary = dark
      ? AppColors._darkTextPrimary
      : AppColors._lightTextPrimary;
  final textSecondary = dark
      ? AppColors._darkTextSecondary
      : AppColors._lightTextSecondary;
  final border = dark ? AppColors._darkBorder : AppColors._lightBorder;
  final primarySoft = dark
      ? AppColors._darkPrimarySoft
      : AppColors._lightPrimarySoft;
  final danger = dark ? AppColors._darkDanger : AppColors._lightDanger;
  return ThemeData(
    brightness: dark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: background,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: dark ? Brightness.dark : Brightness.light,
        ).copyWith(
          primary: AppColors.primary,
          onPrimary: AppColors._lightTextPrimary,
          primaryContainer: primarySoft,
          surface: surface,
          onSurface: textPrimary,
          outline: border,
          error: danger,
        ),
    useMaterial3: true,
    fontFamily: GoogleFonts.outfit().fontFamily,
    textTheme: TextTheme(
      titleLarge: TextStyle(color: textPrimary, fontWeight: FontWeight.bold),
      bodyMedium: TextStyle(color: textPrimary),
      bodySmall: TextStyle(color: textSecondary),
    ),
  );
}

class AppThemeController extends ChangeNotifier {
  AppThemeController(this._storageReady);

  final Future<void> _storageReady;
  bool _isDarkMode = false;

  bool get isDarkMode => _isDarkMode;

  Future<void> load() async {
    await _storageReady;
    if (Hive.isBoxOpen('settingsBox')) {
      try {
        _isDarkMode = Hive.box<dynamic>('settingsBox').get('darkMode') == true;
      } catch (e) {
        debugPrint('Could not load theme preference: $e');
      }
      AppColors.darkMode = _isDarkMode;
      notifyListeners();
    }
  }

  Future<void> setDarkMode(bool enabled) async {
    _isDarkMode = enabled;
    AppColors.darkMode = enabled;
    notifyListeners();
    await _storageReady;
    if (Hive.isBoxOpen('settingsBox')) {
      try {
        await Hive.box<dynamic>('settingsBox').put('darkMode', enabled);
      } catch (e) {
        debugPrint('Could not save theme preference: $e');
      }
    }
  }
}
