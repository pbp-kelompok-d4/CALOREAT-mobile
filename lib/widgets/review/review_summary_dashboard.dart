import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/models/review.dart';
import 'package:material_ui/material_ui.dart';

class ReviewSummaryDashboard extends StatelessWidget {
  const ReviewSummaryDashboard({super.key, required this.reviews});

  final List<Review> reviews;

  static const int _filledStarRune = 0x2605; // '★'
  static const int _maxStars = 5;

  static int _parseRating(String star) {
    var count = 0;
    for (final rune in star.runes) {
      if (rune == _filledStarRune) {
        count++;
      }
    }
    return count.clamp(0, _maxStars);
  }

  static String _formatCount(int count) {
    final digits = count.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  IconData _starIconFor(int position, double average) {
    final delta = average - (position - 1);
    if (delta >= 0.75) {
      return Icons.star_rounded;
    }
    if (delta >= 0.25) {
      return Icons.star_half_rounded;
    }
    return Icons.star_outline_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final counts = <int, int>{5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    var ratedCount = 0;
    var ratingSum = 0;

    for (final review in reviews) {
      final rating = _parseRating(review.star);
      if (rating >= 1 && rating <= _maxStars) {
        counts[rating] = (counts[rating] ?? 0) + 1;
        ratingSum += rating;
        ratedCount++;
      }
    }

    final totalReviews = reviews.length;
    final average = ratedCount == 0 ? 0.0 : ratingSum / ratedCount;
    final formattedAverage = average.toStringAsFixed(1);
    final reviewLabel =
        '${_formatCount(totalReviews)} ${totalReviews == 1 ? 'review' : 'reviews'}';

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Semantics(
              label:
                  'Average rating $formattedAverage out of $_maxStars stars, $reviewLabel',
              excludeSemantics: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    formattedAverage,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 44,
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                      letterSpacing: -1.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 2,
                    children: [
                      for (var i = 1; i <= _maxStars; i++)
                        Icon(
                          _starIconFor(i, average),
                          size: 18,
                          color:
                              _starIconFor(i, average) ==
                                  Icons.star_outline_rounded
                              ? AppColors.border
                              : AppColors.primary,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    reviewLabel,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 1,
              margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              color: AppColors.border,
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  for (var star = _maxStars; star >= 1; star--)
                    _RatingBreakdownRow(
                      star: star,
                      ratio: ratedCount == 0
                          ? 0.0
                          : (counts[star] ?? 0) / ratedCount,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RatingBreakdownRow extends StatelessWidget {
  const _RatingBreakdownRow({required this.star, required this.ratio});

  final int star;
  final double ratio;

  @override
  Widget build(BuildContext context) {
    final percent = (ratio * 100).round();

    return Semantics(
      label: '$star ${star == 1 ? 'star' : 'stars'}: $percent percent',
      excludeSemantics: true,
      child: Row(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 14),
            child: Text(
              '$star',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Container(
                height: 8,
                color: AppColors.surfaceSubtle,
                alignment: Alignment.centerLeft,
                child: ratio > 0
                    ? FractionallySizedBox(
                        widthFactor: ratio.clamp(0.04, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(width: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 36),
            child: Text(
              '$percent%',
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
