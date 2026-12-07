import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/widgets/review/review_star_filter.dart';
import 'package:material_ui/material_ui.dart';

class ReviewFilterHeaderDelegate extends SliverPersistentHeaderDelegate {
  const ReviewFilterHeaderDelegate({
    required this.height,
    required this.backgroundColor,
    required this.selectedStar,
    required this.onSelected,
  });

  final double height;
  final Color backgroundColor;
  final int? selectedStar;
  final ValueChanged<int?> onSelected;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        border: overlapsContent
            ? const Border(bottom: BorderSide(color: AppColors.border))
            : null,
      ),
      child: Align(
        alignment: Alignment.center,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: ReviewStarFilter(
            selectedStar: selectedStar,
            onSelected: onSelected,
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant ReviewFilterHeaderDelegate oldDelegate) {
    return oldDelegate.height != height ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.selectedStar != selectedStar;
  }
}
