import 'package:caloreat_mobile/widgets/app_bar.dart';
import 'package:caloreat_mobile/widgets/bottom_navbar.dart';
import 'package:caloreat_mobile/widgets/home/community_reviews_card.dart';
import 'package:caloreat_mobile/widgets/home/home_search_bar.dart';
import 'package:caloreat_mobile/widgets/home/isi_piringku_card.dart';
import 'package:material_ui/material_ui.dart';

class MyHomePageGuest extends StatelessWidget {
  const MyHomePageGuest({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBars(),
      body: Padding(
        padding: EdgeInsetsGeometry.all(12),
        child: Column(
          children: [
            HomeSearchBar(),
            const SizedBox(height: 10),
            IsiPiringkuCard(),
            const SizedBox(height: 10),
            CommunityReviewsCard(),
            const SizedBox(height: 10),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 0),
    );
  }
}
