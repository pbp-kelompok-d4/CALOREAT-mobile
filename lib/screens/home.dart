import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:caloreat_mobile/widgets/app_bar.dart';
import 'package:caloreat_mobile/widgets/bottom_navbar.dart';
import 'package:caloreat_mobile/widgets/home/calorie_hero_card.dart';
import 'package:caloreat_mobile/widgets/home/community_reviews_card.dart';
import 'package:caloreat_mobile/widgets/home/guest_hero_card.dart';
import 'package:caloreat_mobile/widgets/home/home_date_streak_line.dart';
import 'package:caloreat_mobile/widgets/home/home_search_bar.dart';
import 'package:caloreat_mobile/widgets/home/portion_card.dart';
import 'package:caloreat_mobile/widgets/home/today_meals_card.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    context.watch<AppThemeController>();
    final auth = context.watch<AuthState>();
    final isLoggedIn = auth.isLoggedIn;
    final name = auth.user?.name.trim() ?? '';
    final title = isLoggedIn
        ? (name.isEmpty ? 'Hello!' : 'Hello, $name!')
        : 'Welcome to Caloreat';

    return Scaffold(
      appBar: AppBars(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.left,
                    style: GoogleFonts.outfit(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 36,
                    ),
                  ),
                  if (isLoggedIn) ...[
                    const SizedBox(height: 2),
                    HomeDateStreakLine(),
                  ] else ...[
                    const SizedBox(height: 2),
                    Text(
                      'Explore healthy food & balanced portions',
                      textAlign: TextAlign.left,
                      style: GoogleFonts.outfit(
                        color: AppColors.textSecondary,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (isLoggedIn) CalorieHeroCard() else const GuestHeroCard(),
            const SizedBox(height: 24),
            HomeSearchBar(),
            const SizedBox(height: 15),
            if (isLoggedIn) ...[TodayMealsCard(), const SizedBox(height: 15)],
            IsiPiringkuCard(),
            const SizedBox(height: 15),
            CommunityReviewsCard(),
            const SizedBox(height: 15),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavBar(currentIndex: 0),
    );
  }
}
