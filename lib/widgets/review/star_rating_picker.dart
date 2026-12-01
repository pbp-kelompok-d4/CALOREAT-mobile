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

  static String _ratingLabel(int rating) {
    return switch (rating) {
      1 => '1 / 5 · Poor',
      2 => '2 / 5 · Fair',
      3 => '3 / 5 · Good',
      4 => '4 / 5 · Great!',
      _ => '5 / 5 · Amazing!',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Your rating',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              _ratingLabel(rating),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: const Color(0xFF8F6700),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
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
        Text(
          'Tap a star to rate (minimum 1 star)',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
