import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/models/calorie_models.dart';
import 'package:caloreat_mobile/screens/calorie.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:caloreat_mobile/services/calorie_api_client.dart';
import 'package:caloreat_mobile/widgets/app_bar.dart';
import 'package:caloreat_mobile/widgets/bottom_navbar.dart';
import 'package:caloreat_mobile/widgets/home/calorie_hero_card.dart';
import 'package:caloreat_mobile/widgets/home/community_reviews_card.dart';
import 'package:caloreat_mobile/widgets/home/home_search_bar.dart';
import 'package:caloreat_mobile/widgets/home/portion_card.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class MyHomePageUser extends StatefulWidget {
  const MyHomePageUser({super.key});

  @override
  State<MyHomePageUser> createState() => _MyHomePageUserState();
}

class _MyHomePageUserState extends State<MyHomePageUser> {
  late Future<CalorieSummary> _summaryFuture;

  static String _todayIso() {
    final now = DateTime.now();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    return '${now.year}-$month-$day';
  }

  Future<CalorieSummary> _fetchSummary() async {
    final token = context.read<AuthState>().token;
    if (token == null || token.isEmpty) {
      throw const CalorieApiException(401, 'Not logged in.');
    }
    return context.read<CalorieApiClient>().getSummary(token, _todayIso());
  }

  @override
  void initState() {
    super.initState();
    _summaryFuture = _fetchSummary();
  }

  Future<void> _reload() async {
    final future = _fetchSummary();
    setState(() {
      _summaryFuture = future;
    });
    try {
      await future;
    } catch (_) {
      // Handled by FutureBuilder error state.
    }
  }

  void _openCalorieTracker() {
    BottomNavBar.navigateToTab(context, const CaloriePage());
  }

  @override
  Widget build(BuildContext context) {
    final name = context.watch<AuthState>().user?.name.trim() ?? '';
    final greeting = name.isEmpty ? 'Hello' : 'Hello, $name';

    return Scaffold(
      appBar: AppBars(),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greeting,
                      textAlign: TextAlign.left,
                      style: GoogleFonts.outfit(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 36,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              FutureBuilder<CalorieSummary>(
                future: _summaryFuture,
                builder: (context, snapshot) {
                  return CalorieHeroCard(
                    summary: snapshot.data,
                    isLoading:
                        snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData,
                    errorMessage: snapshot.hasError && !snapshot.hasData
                        ? '${snapshot.error}'
                        : null,
                    onRetry: _reload,
                    onTap: _openCalorieTracker,
                  );
                },
              ),
              const SizedBox(height: 24),
              const HomeSearchBar(),
              const SizedBox(height: 15),
              const IsiPiringkuCard(),
              const SizedBox(height: 15),
              const CommunityReviewsCard(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 0),
    );
  }
}
