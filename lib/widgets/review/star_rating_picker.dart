import 'package:caloreat_mobile/main.dart';
import 'package:material_ui/material_ui.dart';

class StarRatingPicker extends StatelessWidget {
  const StarRatingPicker({
    super.key,
    required this.rating,
    required this.onChanged,
  });

  final int rating;
  final ValueChanged<int> onChanged;

  static const int maxStars = 5;

  static String toStarString(int rating) {
    final clamped = rating.clamp(1, maxStars);
    return '${'★' * clamped}${'☆' * (maxStars - clamped)}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEA),
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (int star = 1; star <= maxStars; star++)
                Semantics(
                  selected: star == rating,
                  button: true,
                  label: '$star out of $maxStars stars',
                  child: IconButton(
                    onPressed: () => onChanged(star),
                    tooltip: '$star ${star == 1 ? 'star' : 'stars'}',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(
                      star <= rating ? Icons.star : Icons.star_outline,
                      size: 32,
                      color: star <= rating
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
      ],
    );
  }
}
