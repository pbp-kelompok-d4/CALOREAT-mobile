import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/models/review.dart';
import 'package:material_ui/material_ui.dart';

class StarRatingPicker extends StatelessWidget {
  const StarRatingPicker({
    super.key,
    required this.rating,
    required this.onChanged,
    this.enabled = true,
  });

  final int rating;
  final ValueChanged<int> onChanged;
  final bool enabled;

  static const int maxStars = Review.maxStars;

  static String toStarString(int rating) {
    final clamped = rating.clamp(1, maxStars);
    return '${'★' * clamped}${'☆' * (maxStars - clamped)}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.darkMode
            ? AppColors.surfaceSubtle
            : const Color(0xFFFFFBEA),
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (int star = 1; star <= maxStars; star++)
            Semantics(
              selected: star == rating,
              child: IconButton(
                onPressed: enabled ? () => onChanged(star) : null,
                tooltip: '$star out of $maxStars stars',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  star <= rating
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 32,
                  color: AppColors.darkMode
                      ? AppColors.primaryDark
                      : AppColors.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
