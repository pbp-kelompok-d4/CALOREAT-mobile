import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:caloreat_mobile/widgets/app_bar.dart';
import 'package:caloreat_mobile/widgets/bottom_navbar.dart';
import 'package:caloreat_mobile/widgets/home/home_search_bar.dart';
import 'package:caloreat_mobile/widgets/home/portion_card.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class MyHomePageUser extends StatelessWidget {
  const MyHomePageUser({super.key});

  @override
  Widget build(BuildContext context) {
    final name = context.watch<AuthState>().user?.name.trim() ?? '';
    final greeting = name.isEmpty ? 'Good Morning' : 'Good Morning, $name';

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
                    greeting,
                    textAlign: TextAlign.left,
                    style: GoogleFonts.outfit(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 40,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            const HomeSearchBar(),
            const SizedBox(height: 15),
            const IsiPiringkuCard(),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 0),
    );
  }
}
