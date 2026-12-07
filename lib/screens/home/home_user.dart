import 'package:caloreat_mobile/widgets/app_bar.dart';
import 'package:caloreat_mobile/widgets/bottom_navbar.dart';
import 'package:material_ui/material_ui.dart';

class MyHomePageUser extends StatelessWidget {
  const MyHomePageUser({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBars(),
      body: Padding(
        padding: EdgeInsetsGeometry.all(12),
        child: Column(children: []),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 0),
    );
  }
}
