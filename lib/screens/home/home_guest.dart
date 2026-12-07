import 'package:caloreat_mobile/widgets/app_bar.dart';
import 'package:caloreat_mobile/widgets/bottom_navbar.dart';
import 'package:caloreat_mobile/widgets/home/community_reviews_card.dart';
import 'package:caloreat_mobile/widgets/home/guest_hero_card.dart';
import 'package:caloreat_mobile/widgets/home/home_search_bar.dart';
import 'package:caloreat_mobile/widgets/home/isi_piringku_card.dart';
import 'package:material_ui/material_ui.dart';

class MyHomePageGuest extends StatelessWidget {
  const MyHomePageGuest({super.key});

  @override
  Widget build(BuildContext context) {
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
                    'Welcome to Caloreat',
                    style: Theme.of(context).primaryTextTheme.titleLarge!
                        .copyWith(fontWeight: FontWeight.bold, fontSize: 30),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Explore healthy food & balanced portions',
                    style: Theme.of(context).primaryTextTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const GuestHeroCard(),
            const SizedBox(height: 15),
            const HomeSearchBar(),
            const SizedBox(height: 15),
            const IsiPiringkuCard(),
            const SizedBox(height: 15),
            const CommunityReviewsCard(),
            const SizedBox(height: 15),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 0),
    );
  }
}
