import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/models/calorie_models.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

class CalorieHeroCard extends StatelessWidget {
  const CalorieHeroCard({
    super.key,
    required this.summary,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
    this.onTap,
  });

  final CalorieSummary? summary;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final VoidCallback? onTap;

  static String _formatWhole(num value) {
    final rounded = value.round();
    final isNegative = rounded < 0;
    final digits = rounded.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[i]);
    }
    return isNegative ? '-$buffer' : buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.textPrimary,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
            child: _buildBody(),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (isLoading && summary == null) {
      return const SizedBox(
        height: 176,
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (errorMessage != null && summary == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                color: AppColors.onHeroMuted,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Could not load today\'s calories',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Check your connection and try again.',
            style: GoogleFonts.outfit(
              color: AppColors.onHeroMuted,
              fontSize: 13,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      );
    }

    final data = summary;
    final goal = data?.goalKcal;
    if (data == null || goal == null || goal <= 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Set your daily calorie target',
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Complete your calorie profile to track daily kcal and macros.',
            style: GoogleFonts.outfit(
              color: AppColors.onHeroMuted,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: onTap,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textPrimary,
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: GoogleFonts.outfit(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: const Text('Set up profile'),
          ),
        ],
      );
    }

    final consumed = data.consumedKcal;
    final ratio = (consumed / goal).clamp(0.0, 1.0);
    final percent = ((consumed / goal) * 100).round();
    final overGoal = data.overGoal || consumed > goal;
    final headlineNumber = overGoal
        ? _formatWhole(consumed - goal)
        : _formatWhole(
            (data.remainingKcal ?? (goal - consumed)).clamp(0, goal),
          );
    final headlineSubtitle = overGoal ? 'kcal over today' : 'kcal left today';

    final carbsTarget = data.carbsTargetGrams ?? (goal * 0.50 / 4);
    final proteinTarget = data.proteinTargetGrams ?? (goal * 0.20 / 4);
    final fatTarget = data.fatTargetGrams ?? (goal * 0.30 / 9);

    final statusBg = overGoal ? AppColors.overGoalBg : AppColors.onTrackBg;
    final statusColor = overGoal
        ? AppColors.overGoalText
        : AppColors.onTrackText;
    final statusText = overGoal
        ? 'Over goal · $percent%'
        : 'On track · $percent%';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Semantics(
              label:
                  '${_formatWhole(consumed)} of ${_formatWhole(goal)} calories consumed, $percent percent',
              excludeSemantics: true,
              child: SizedBox(
                width: 112,
                height: 112,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: ratio,
                        strokeWidth: 11,
                        strokeCap: StrokeCap.round,
                        backgroundColor: AppColors.heroTrack,
                        color: overGoal
                            ? AppColors.overGoalText
                            : AppColors.primary,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _formatWhole(consumed),
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            height: 1.05,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'of ${_formatWhole(goal)}',
                          style: GoogleFonts.outfit(
                            color: AppColors.onHeroMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    headlineNumber,
                    style: GoogleFonts.outfit(
                      color: overGoal
                          ? AppColors.overGoalText
                          : AppColors.primary,
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                      letterSpacing: -1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    headlineSubtitle,
                    style: GoogleFonts.outfit(
                      color: AppColors.onHeroMuted,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            statusText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              color: statusColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Container(height: 1, color: AppColors.heroDivider),
        const SizedBox(height: 16),
        Row(
          spacing: 14,
          children: [
            Expanded(
              child: _HeroMacroColumn(
                label: 'Carbs',
                consumed: data.carbsGrams,
                target: carbsTarget,
                color: AppColors.primary,
              ),
            ),
            Expanded(
              child: _HeroMacroColumn(
                label: 'Protein',
                consumed: data.proteinGrams,
                target: proteinTarget,
                color: AppColors.success,
              ),
            ),
            Expanded(
              child: _HeroMacroColumn(
                label: 'Fat',
                consumed: data.fatGrams,
                target: fatTarget,
                color: AppColors.fat,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeroMacroColumn extends StatelessWidget {
  const _HeroMacroColumn({
    required this.label,
    required this.consumed,
    required this.target,
    required this.color,
  });

  final String label;
  final double consumed;
  final double target;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = target <= 0 ? 0.0 : (consumed / target).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.outfit(
            color: AppColors.onHeroMuted,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${consumed.round()} / ${target.round()}g',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 5,
            color: color,
            backgroundColor: AppColors.heroTrack,
          ),
        ),
      ],
    );
  }
}
