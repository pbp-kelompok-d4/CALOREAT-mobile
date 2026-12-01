import 'package:caloreat_mobile/main.dart';
import 'package:material_ui/material_ui.dart';

class ReviewStar extends StatelessWidget {
  const ReviewStar({
    super.key,
    required this.starAmount,
    this.size = 18,
    this.filledColor = AppColors.primary,
    this.outlinedColor = AppColors.textSecondary,
  });

  final String starAmount;
  final double size;
  final Color filledColor;
  final Color outlinedColor;

  static const int _maxStars = 5;
  static const int _filledStarRune = 0x2605; // '★'

  @override
  Widget build(BuildContext context) {
    final starStates = <bool>[
      for (final rune in starAmount.runes.take(_maxStars))
        rune == _filledStarRune,
    ];
    while (starStates.length < _maxStars) {
      starStates.add(false);
    }

    final filledCount = starStates.where((isFilled) => isFilled).length;

    return Semantics(
      label: '$filledCount out of $_maxStars stars',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 3,
        children: [
          for (final isFilled in starStates)
            Icon(
              isFilled ? Icons.star : Icons.star_outline,
              size: size,
              color: isFilled ? filledColor : outlinedColor,
            ),
        ],
      ),
    );
  }
}
