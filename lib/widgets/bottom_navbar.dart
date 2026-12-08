import 'package:caloreat_mobile/screens/calorie.dart';
import 'package:caloreat_mobile/screens/catalog.dart';
import 'package:caloreat_mobile/screens/home/home_guest.dart';
import 'package:caloreat_mobile/screens/home/home_user.dart';
import 'package:caloreat_mobile/screens/portion.dart';
import 'package:material_ui/material_ui.dart';
import 'package:caloreat_mobile/screens/auth.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap;

  const BottomNavBar({super.key, required this.currentIndex, this.onTap});

  /// Tabs that need an account.
  static const Set<int> _guestLockedTabs = {2};

  static Widget homePage(BuildContext context) {
    final isGuest = !context.read<AuthState>().isLoggedIn;
    return isGuest ? const MyHomePageGuest() : const MyHomePageUser();
  }

  static void navigateToTab(BuildContext context, Widget destination) {
    Navigator.pushAndRemoveUntil(
      context,
      PageRouteBuilder(
        pageBuilder: (_, _, _) => destination,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
      (_) => false,
    );
  }

  static void goHome(BuildContext context) {
    navigateToTab(context, homePage(context));
  }

  void _handleTap(BuildContext context, int index) {
    if (onTap != null) {
      onTap!(index);
      return;
    }

    if (index == currentIndex) return;

    final isGuest = !context.read<AuthState>().isLoggedIn;
    if (isGuest && _guestLockedTabs.contains(index)) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AuthPage()),
      );
      return;
    }

    final Widget destination = switch (index) {
      0 => homePage(context),
      1 => const CatalogPage(),
      2 => const CaloriePage(),
      3 => const PortionPage(),
      _ => homePage(context),
    };

    navigateToTab(context, destination);
  }

  @override
  Widget build(BuildContext context) {
    final navBar = BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      currentIndex: currentIndex,
      onTap: (index) => _handleTap(context, index),
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home_outlined),
          activeIcon: Icon(Icons.home),
          label: 'Home',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.search_outlined),
          activeIcon: Icon(Icons.search),
          label: 'Catalog',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.local_fire_department_outlined),
          activeIcon: Icon(Icons.local_fire_department),
          label: 'Calorie',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.pie_chart_outline),
          activeIcon: Icon(Icons.pie_chart),
          label: 'Portion',
        ),
      ],
    );

    if (currentIndex == 0 || onTap != null) {
      return navBar;
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        goHome(context);
      },
      child: navBar,
    );
  }
}
