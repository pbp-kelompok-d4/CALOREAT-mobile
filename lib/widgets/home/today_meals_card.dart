import 'dart:async';

import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/models/calorie_models.dart';
import 'package:caloreat_mobile/screens/calorie.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:caloreat_mobile/services/calorie_api_client.dart';
import 'package:caloreat_mobile/widgets/bottom_navbar.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class TodayMealsCard extends StatefulWidget {
  const TodayMealsCard({super.key});

  @override
  State<TodayMealsCard> createState() => _TodayMealsCardState();
}

class _TodayMealsCardState extends State<TodayMealsCard>
    with WidgetsBindingObserver {
  Future<List<CalorieEntry>>? _entriesFuture;
  String? _loadedToken;
  String? _loadedDate;
  Timer? _dayRolloverTimer;

  static const _meals = <(String, String, IconData, Color)>[
    ('breakfast', 'Breakfast', Icons.wb_sunny_outlined, Color(0xFFFFF2C5)),
    ('lunch', 'Lunch', Icons.wb_sunny_outlined, Color(0xFFFFEFEB)),
    ('dinner', 'Dinner', Icons.nightlight_outlined, Color(0xFFEAF2FF)),
    ('snack', 'Snack', Icons.local_cafe_outlined, Color(0xFFEAF7F0)),
  ];

  static String _todayIso() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  Future<List<CalorieEntry>> _loadEntries(String? token, String date) {
    if (token == null || token.isEmpty) {
      return Future.error(const CalorieApiException(401, 'Not logged in.'));
    }
    return context.read<CalorieApiClient>().getEntries(token, date);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = context.watch<AuthState>().token;
    final date = _todayIso();
    if (_entriesFuture == null ||
        token != _loadedToken ||
        date != _loadedDate) {
      _loadedToken = token;
      _loadedDate = date;
      _entriesFuture = _loadEntries(token, date);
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
      _entriesFuture = _loadEntries(token, date);
    });
  }

  void _openTracker(String meal) {
    BottomNavBar.navigateToTab(context, CaloriePage(initialMeal: meal));
  }

  String _formatKcal(double value) => value.round().toString();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<CalorieEntry>>(
      key: ValueKey('$_loadedToken|$_loadedDate'),
      future: _entriesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const _MealsLoadingCard();
        }
        if (snapshot.hasError && !snapshot.hasData) {
          return _MealsErrorCard(onRetry: _reload);
        }

        final entries = snapshot.data ?? const <CalorieEntry>[];
        final totalKcal = entries.fold<double>(
          0,
          (total, entry) => total + entry.kcal,
        );
        return Container(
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
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        "Today's meals",
                        style: GoogleFonts.outfit(
                          color: AppColors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${_formatKcal(totalKcal)} kcal logged',
                      style: GoogleFonts.outfit(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              for (var index = 0; index < _meals.length; index++) ...[
                _HomeMealRow(
                  meal: _meals[index],
                  entries: entries
                      .where((entry) => entry.meal == _meals[index].$1)
                      .toList(growable: false),
                  onAdd: () => _openTracker(_meals[index].$1),
                  formatKcal: _formatKcal,
                ),
                if (index < _meals.length - 1)
                  const Divider(height: 1, color: AppColors.border),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _HomeMealRow extends StatelessWidget {
  const _HomeMealRow({
    required this.meal,
    required this.entries,
    required this.onAdd,
    required this.formatKcal,
  });

  final (String, String, IconData, Color) meal;
  final List<CalorieEntry> entries;
  final VoidCallback onAdd;
  final String Function(double) formatKcal;

  String _formatGrams(double value) => value % 1 == 0
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final totalKcal = entries.fold<double>(
      0,
      (total, entry) => total + entry.kcal,
    );
    final iconColor = switch (meal.$1) {
      'breakfast' => const Color(0xFFAA7A00),
      'lunch' => const Color(0xFFE6533A),
      'dinner' => const Color(0xFF3478E5),
      _ => const Color(0xFF138655),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: meal.$4,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(meal.$3, color: iconColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meal.$2,
                  style: GoogleFonts.outfit(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (entries.isEmpty)
                  Text(
                    'Nothing logged yet',
                    style: GoogleFonts.outfit(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  )
                else
                  for (final entry in entries)
                    Text(
                      '- ${_formatGrams(entry.grams)}g : ${entry.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
              ],
            ),
          ),
          if (entries.isNotEmpty) ...[
            const SizedBox(width: 8),
            Text(
              '${formatKcal(totalKcal)} kcal',
              style: GoogleFonts.outfit(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(width: 8),
          if (entries.isNotEmpty)
            IconButton.filledTonal(
              onPressed: onAdd,
              tooltip: 'Add to ${meal.$2.toLowerCase()}',
              icon: const Icon(Icons.add),
              style: IconButton.styleFrom(
                minimumSize: const Size(44, 44),
                backgroundColor: AppColors.surfaceSubtle,
                foregroundColor: AppColors.textPrimary,
              ),
            )
          else
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 42),
                padding: const EdgeInsets.symmetric(horizontal: 13),
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textPrimary,
              ),
            ),
        ],
      ),
    );
  }
}

class _MealsLoadingCard extends StatelessWidget {
  const _MealsLoadingCard();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(24),
      child: CircularProgressIndicator(color: AppColors.primary),
    ),
  );
}

class _MealsErrorCard extends StatelessWidget {
  const _MealsErrorCard({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      children: [
        const Expanded(child: Text("Couldn't load today's meals.")),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}
