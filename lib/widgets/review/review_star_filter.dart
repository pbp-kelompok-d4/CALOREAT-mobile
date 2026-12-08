import 'package:caloreat_mobile/main.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class ReviewStarFilter extends StatelessWidget {
  const ReviewStarFilter({
    super.key,
    required this.selectedStar,
    required this.onSelected,
  });

  /// `null` shows all reviews; `1`..`5` filters to that exact star rating.
  final int? selectedStar;
  final ValueChanged<int?> onSelected;

  static const List<int?> _options = <int?>[null, 5, 4, 3, 2, 1];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          for (final star in _options)
            _buildChip(context, star: star, isSelected: selectedStar == star),
        ],
      ),
    );
  }

  Widget _buildChip(
    BuildContext context, {
    required int? star,
    required bool isSelected,
  }) {
    final foregroundColor = isSelected
        ? (AppColors.darkMode ? AppColors.background : Colors.white)
        : AppColors.textPrimary;
    final semanticsLabel = star == null
        ? 'All ratings'
        : '$star ${star == 1 ? 'star' : 'stars'}';

    return ChoiceChip(
      label: Semantics(
        label: semanticsLabel,
        excludeSemantics: true,
        child: star == null
            ? const Text('All')
            : Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 3,
                children: [
                  Text('$star'),
                  const Icon(
                    Icons.star_rounded,
                    size: 15,
                    color: AppColors.primary,
                  ),
                ],
              ),
      ),
      selected: isSelected,
      showCheckmark: false,
      onSelected: (_) {
        HapticFeedback.mediumImpact();
        onSelected(star);
      },
      selectedColor: AppColors.textPrimary,
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      labelStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: foregroundColor,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
        fontSize: 14,
      ),
      side: BorderSide(
        color: isSelected ? AppColors.textPrimary : AppColors.border,
      ),
      shape: const StadiumBorder(),
    );
  }
}
