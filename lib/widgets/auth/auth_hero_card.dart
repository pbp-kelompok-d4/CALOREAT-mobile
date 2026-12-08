import 'package:caloreat_mobile/main.dart';
import 'package:material_ui/material_ui.dart';

class AuthHeroCard extends StatelessWidget {
  const AuthHeroCard({super.key, required this.badge});

  final String badge;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.darkMode ? AppColors.surface : AppColors.textPrimary,
        borderRadius: BorderRadius.circular(28),
        border: AppColors.darkMode
            ? Border.all(color: AppColors.border)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.auto_awesome,
                  size: 14,
                  color: AppColors.darkMode
                      ? AppColors.primaryDark
                      : AppColors.primary,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    badge,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.darkMode
                          ? AppColors.primaryDark
                          : AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Know your meal,\nown your goal.',
            style: textTheme.titleLarge?.copyWith(
              color: AppColors.darkMode
                  ? AppColors.textPrimary
                  : Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}
