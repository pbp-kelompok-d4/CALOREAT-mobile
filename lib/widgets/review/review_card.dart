import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/models/review.dart';
import 'package:caloreat_mobile/widgets/review/delete_review_btn.dart';
import 'package:caloreat_mobile/widgets/review/review_star.dart';
import 'package:material_ui/material_ui.dart';

class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.review, this.onDeleted});

  final Review review;
  final VoidCallback? onDeleted;

  static const List<(Color background, Color foreground)> _avatarPalettes = [
    (Color(0xFFECF9F2), Color(0xFF117A49)), // Emerald
    (Color(0xFFFFF1ED), Color(0xFFC44327)), // Coral
    (Color(0xFFFFF3C4), Color(0xFF7A5800)), // Saffron
    (Color(0xFFEFF6FF), Color(0xFF2563EB)), // Cobalt
  ];

  String get _initial {
    final trimmed = review.customerName.trim();
    if (trimmed.isEmpty) return '?';
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }

  (Color, Color) get _avatarColors {
    final name = review.customerName.trim();
    final index = name.isEmpty ? 0 : name.codeUnits.reduce((a, b) => a + b);
    return _avatarPalettes[index % _avatarPalettes.length];
  }

  @override
  Widget build(BuildContext context) {
    final isOwnReview = review.canEdit;
    final (avatarBg, avatarFg) = _avatarColors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isOwnReview ? AppColors.primary : AppColors.border,
          width: isOwnReview ? 1.5 : 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: avatarBg,
                  ),
                  child: Text(
                    _initial,
                    style: textTheme.bodyMedium?.copyWith(
                      color: avatarFg,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            review.customerName,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (isOwnReview) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Your review',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      review.date,
                      style: textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ReviewStar(starAmount: review.star, size: 16),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            review.content,
            style: textTheme.bodyMedium?.copyWith(
              height: 1.45,
              color: AppColors.textPrimary,
            ),
          ),
          if (review.canDelete &&
              review.id != null &&
              review.id!.isNotEmpty) ...[
            const SizedBox(height: 3),
            Align(
              alignment: Alignment.centerRight,
              child: DeleteReviewBtn(
                key: ValueKey(review.id),
                reviewId: review.id!,
                onDeleted: onDeleted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
