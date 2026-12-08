import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/screens/auth.dart';
import 'package:caloreat_mobile/screens/calorie.dart';
import 'package:caloreat_mobile/screens/catalog.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:caloreat_mobile/widgets/bottom_navbar.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class HomeSearchBar extends StatefulWidget {
  const HomeSearchBar({super.key, this.hintText = 'Search food...'});

  final String hintText;

  @override
  State<HomeSearchBar> createState() => _HomeSearchBarState();
}

class _HomeSearchBarState extends State<HomeSearchBar> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(String value) {
    final query = value.trim();
    FocusScope.of(context).unfocus();
    BottomNavBar.navigateToTab(
      context,
      CatalogPage(initialQuery: query.isEmpty ? null : query),
    );
  }

  void _openBarcodeLookup() {
    HapticFeedback.mediumImpact();
    if (!context.read<AuthState>().isLoggedIn) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AuthPage(initialIsLogin: true)),
      );
      return;
    }
    BottomNavBar.navigateToTab(
      context,
      const CaloriePage(initialBarcodeLookup: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _controller,
        textInputAction: TextInputAction.search,
        textAlignVertical: TextAlignVertical.center,
        onTap: HapticFeedback.mediumImpact,
        onSubmitted: _submit,
        style: GoogleFonts.outfit(color: AppColors.textPrimary, fontSize: 15),
        decoration: InputDecoration(
          hintText: widget.hintText,
          hintStyle: GoogleFonts.outfit(
            color: AppColors.textSecondary,
            fontSize: 15,
          ),
          prefixIcon: const Padding(
            padding: EdgeInsets.only(left: 16, right: 10),
            child: Icon(
              Icons.search_rounded,
              color: AppColors.textSecondary,
              size: 22,
            ),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 44,
            minHeight: 48,
          ),
          suffixIcon: Padding(
            padding: const EdgeInsets.only(right: 6),
            child: IconButton.filledTonal(
              onPressed: _openBarcodeLookup,
              tooltip: 'Enter a barcode',
              icon: const Icon(Icons.qr_code_scanner_rounded),
              style: IconButton.styleFrom(
                minimumSize: const Size(44, 44),
                backgroundColor: AppColors.surfaceSubtle,
                foregroundColor: AppColors.textPrimary,
              ),
            ),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }
}
