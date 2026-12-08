import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/screens/auth.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

class GuestHeroCard extends StatelessWidget {
  const GuestHeroCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.darkMode ? AppColors.surface : AppColors.textPrimary,
        borderRadius: BorderRadius.circular(24),
        border: AppColors.darkMode
            ? Border.all(color: AppColors.border)
            : null,
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Unlock your daily calorie target',
            style: GoogleFonts.outfit(
              color: AppColors.darkMode ? AppColors.textPrimary : Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Sign in to track daily kcal, carbs, protein & fat, log meals, and keep your streak going.',
            style: GoogleFonts.outfit(
              color: AppColors.darkMode
                  ? AppColors.textSecondary
                  : const Color(0xFF9B9589),
              fontSize: 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AuthPage(initialIsLogin: false),
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.darkMode
                        ? const Color(0xFF211F1A)
                        : AppColors.textPrimary,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    textStyle: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: const Text('Create account'),
                ),
              ),
              OutlinedButton(
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AuthPage(initialIsLogin: true),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.darkMode
                      ? AppColors.surfaceSubtle
                      : const Color(0x14FFFFFF),
                  foregroundColor: AppColors.darkMode
                      ? AppColors.textPrimary
                      : Colors.white,
                  side: BorderSide(
                    color: AppColors.darkMode
                        ? AppColors.border
                        : const Color(0x38FFFFFF),
                  ),
                  minimumSize: const Size(0, 52),
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('Log in'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
