import 'dart:async';

import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/models/calorie_models.dart';
import 'package:caloreat_mobile/screens/calorie.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:caloreat_mobile/services/calorie_api_client.dart';
import 'package:caloreat_mobile/widgets/bottom_navbar.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class CalorieHeroCard extends StatefulWidget {
  const CalorieHeroCard({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  State<CalorieHeroCard> createState() => _CalorieHeroCardState();
}

class _CalorieHeroCardState extends State<CalorieHeroCard>
    with WidgetsBindingObserver {
  Future<CalorieSummary>? _summaryFuture;
  String? _loadedToken;
  String? _loadedDate;
  Timer? _dayRolloverTimer;

  static String _todayIso() {
    final now = DateTime.now();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    return '${now.year}-$month-$day';
  }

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

  Future<CalorieSummary> _fetchSummary(String? token, String date) async {
    if (token == null || token.isEmpty) {
      throw const CalorieApiException(401, 'Not logged in.');
    }
    return context.read<CalorieApiClient>().getSummary(token, date);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = context.watch<AuthState>().token;
    final date = _todayIso();
    if (_summaryFuture == null ||
        token != _loadedToken ||
        date != _loadedDate) {
      _loadedToken = token;
      _loadedDate = date;
      _summaryFuture = _fetchSummary(token, date);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleDayRollover();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dayRolloverTimer?.cancel();
    super.dispose();
  }

  void _scheduleDayRollover() {
    _dayRolloverTimer?.cancel();
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _dayRolloverTimer = Timer(tomorrow.difference(now), () {
      if (!mounted) return;
      _reload();
      _scheduleDayRollover();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final dateChanged = _loadedDate != _todayIso();
      _scheduleDayRollover();
      if (dateChanged) _reload();
    }
  }

  void _reload() {
    final token = context.read<AuthState>().token;
    final date = _todayIso();
    setState(() {
      _loadedToken = token;
      _loadedDate = date;
      _summaryFuture = _fetchSummary(token, date);
    });
  }

  void _handleTap() {
    HapticFeedback.mediumImpact();
    if (widget.onTap != null) {
      widget.onTap!();
      return;
    }
    BottomNavBar.navigateToTab(context, const CaloriePage());
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.heroSurface,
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
          onTap: _handleTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
            child: FutureBuilder<CalorieSummary>(
              key: ValueKey('$_loadedToken|$_loadedDate'),
              future: _summaryFuture,
              builder: (context, snapshot) {
                return _buildBody(
                  summary: snapshot.data,
                  isLoading:
                      snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData,
                  errorMessage: snapshot.hasError && !snapshot.hasData
                      ? '${snapshot.error}'
                      : null,
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody({
    required CalorieSummary? summary,
    required bool isLoading,
    required String? errorMessage,
  }) {
    if (isLoading && summary == null) {
      return const SizedBox(
        height: 112,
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
              Icon(
                Icons.cloud_off_outlined,
                color: AppColors.onHeroMuted,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Could not load today\'s calories',
                  style: GoogleFonts.outfit(
                    color: AppColors.heroTextPrimary,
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
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.heroTextPrimary,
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
              color: AppColors.heroTextPrimary,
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
            onPressed: _handleTap,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.heroTextPrimary,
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

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Semantics(
              label:
                  '${_formatWhole(consumed)} of ${_formatWhole(goal)} calories consumed, $percent percent',
              excludeSemantics: true,
              child: SizedBox(
                width: 132,
                height: 132,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: ratio,
                        strokeWidth: 12,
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
                            color: AppColors.heroTextPrimary,
                            fontSize: 23,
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
            const SizedBox(width: 22),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      headlineNumber,
                      style: GoogleFonts.outfit(
                        color: overGoal
                            ? AppColors.overGoalText
                            : AppColors.primary,
                        fontSize: 48,
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                        letterSpacing: -1.0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    headlineSubtitle,
                    style: GoogleFonts.outfit(
                      color: AppColors.onHeroMuted,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _GoalStatusBadge(
                    label: overGoal
                        ? 'Over goal · $percent%'
                        : 'On track · $percent%',
                    overGoal: overGoal,
                  ),
                ],
              ),
            ),
          ],
        ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: Divider(height: 1, color: AppColors.heroDivider),
        ),
        Row(
          children: [
            Expanded(
              child: _MacroProgress(
                label: 'Carbs',
                consumed: data.carbsGrams,
                target: data.carbsTargetGrams,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _MacroProgress(
                label: 'Protein',
                consumed: data.proteinGrams,
                target: data.proteinTargetGrams,
                color: AppColors.success,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _MacroProgress(
                label: 'Fat',
                consumed: data.fatGrams,
                target: data.fatTargetGrams,
                color: AppColors.fat,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _GoalStatusBadge extends StatelessWidget {
  const _GoalStatusBadge({required this.label, required this.overGoal});

  final String label;
  final bool overGoal;

  @override
  Widget build(BuildContext context) {
    final foreground = overGoal
        ? AppColors.overGoalText
        : AppColors.onTrackText;
    final background = overGoal ? AppColors.overGoalBg : AppColors.onTrackBg;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: foreground,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              softWrap: true,
              style: GoogleFonts.outfit(
                color: foreground,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroProgress extends StatelessWidget {
  const _MacroProgress({
    required this.label,
    required this.consumed,
    required this.target,
    required this.color,
  });

  final String label;
  final double consumed;
  final double? target;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = target == null || target! <= 0
        ? 0.0
        : (consumed / target!).clamp(0.0, 1.0);
    final targetLabel = target == null || target! <= 0
        ? '—'
        : target!.round().toString();

    return Semantics(
      label: '$label ${consumed.round()} of $targetLabel grams',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.outfit(
              color: AppColors.onHeroMuted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '${consumed.round()} / $targetLabel${targetLabel == '—' ? '' : 'g'}',
              maxLines: 1,
              style: GoogleFonts.outfit(
                color: AppColors.heroTextPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: AppColors.heroTrack,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
