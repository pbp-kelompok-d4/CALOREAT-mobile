import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/models/review.dart';
import 'package:material_ui/material_ui.dart';

class ReviewStar extends StatelessWidget {
  const ReviewStar({
    super.key,
    required this.starAmount,
    this.size = 18,
    this.filledColor = AppColors.primary,
    this.outlinedColor = AppColors.primary,
  });

  final String starAmount;
  final double size;
  final Color filledColor;
  final Color outlinedColor;

  @override
  Widget build(BuildContext context) {
    final filledCount = Review.parseStarRating(starAmount);

    return Semantics(
      label: '$filledCount out of ${Review.maxStars} stars',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 3,
        children: [
          for (var i = 1; i <= Review.maxStars; i++)
            Icon(
              i <= filledCount
                  ? Icons.star_rounded
                  : Icons.star_outline_rounded,
              size: size,
              color: i <= filledCount ? filledColor : outlinedColor,
            ),
        ],
      ),
    );
  }
}
