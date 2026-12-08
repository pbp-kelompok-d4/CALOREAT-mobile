import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/models/calorie_models.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:caloreat_mobile/services/calorie_api_client.dart';
import 'package:caloreat_mobile/widgets/app_bar.dart';
import 'package:caloreat_mobile/widgets/bottom_navbar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class CaloriePage extends StatefulWidget {
  const CaloriePage({
    super.key,
    this.initialMeal,
    this.initialBarcodeLookup = false,
    this.openProfileEditorOnStart = false,
  });

  final String? initialMeal;
  final bool initialBarcodeLookup;
  final bool openProfileEditorOnStart;

  @override
  State<CaloriePage> createState() => _CaloriePageState();
}

class _CaloriePageState extends State<CaloriePage> {
  final _api = CalorieApiClient();
  late DateTime _selectedDate;
  late Future<_CalorieSnapshot> _snapshotFuture;
  late bool _pendingInitialEntry;
  late bool _pendingInitialProfileEditor;
  bool _saveOutcomeUncertain = false;
  String? _saveOutcomeUncertainDate;

  String get _dateKey => _dateOnly(_selectedDate);

  @override
  void initState() {
    super.initState();
    _selectedDate = _dateOnlyValue(DateTime.now());
    _snapshotFuture = _loadSnapshot();
    _pendingInitialEntry =
        widget.initialMeal != null || widget.initialBarcodeLookup;
    _pendingInitialProfileEditor = widget.openProfileEditorOnStart;
    if (_pendingInitialEntry) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openInitialEntryWhenLoaded();
      });
    }
    if (_pendingInitialProfileEditor) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openInitialProfileEditorWhenLoaded();
      });
    }
  }

  void _openInitialEntryWhenLoaded() {
    if (!_pendingInitialEntry) return;
    final future = _snapshotFuture;
    future.then((_) {
      if (!mounted || !_pendingInitialEntry) return;
      _pendingInitialEntry = false;
      _addEntry(
        meal: widget.initialMeal,
        focusBarcode: widget.initialBarcodeLookup,
      );
    }, onError: (_) {});
  }

  void _openInitialProfileEditorWhenLoaded() {
    if (!_pendingInitialProfileEditor) return;
    final future = _snapshotFuture;
    future.then((snapshot) {
      if (!mounted || !_pendingInitialProfileEditor) return;
      _pendingInitialProfileEditor = false;
      _editProfile(snapshot.profile);
    }, onError: (_) {});
  }

  Future<_CalorieSnapshot> _loadSnapshot({String? date}) async {
    final snapshotDate = date ?? _dateKey;
    final token = context.read<AuthState>().token;
    if (token == null || token.isEmpty) {
      throw const CalorieApiException(
        401,
        'Silakan masuk untuk membuka Calorie Count.',
      );
    }
    final results = await Future.wait<Object>([
      _api.getProfile(token),
      _api.getSummary(token, snapshotDate),
      _api.getEntries(token, snapshotDate),
      _api.getWeekSummary(token, snapshotDate),
    ]);
    return _CalorieSnapshot(
      profile: results[0] as CalorieProfile,
      summary: results[1] as CalorieSummary,
      entries: results[2] as List<CalorieEntry>,
      week: results[3] as List<CalorieDayTotal>,
    );
  }

  void _reload() {
    setState(() {
      _snapshotFuture = _loadSnapshot();
    });
    _openInitialEntryWhenLoaded();
    _openInitialProfileEditorWhenLoaded();
  }

  void _moveDate(int days) {
    final candidate = _selectedDate.add(Duration(days: days));
    if (candidate.isAfter(_dateOnlyValue(DateTime.now()))) return;
    setState(() {
      _selectedDate = candidate;
      _snapshotFuture = _loadSnapshot();
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: _dateOnlyValue(DateTime.now()),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDate = _dateOnlyValue(picked);
      _snapshotFuture = _loadSnapshot();
    });
  }

  Future<void> _editProfile(CalorieProfile profile) async {
    final values = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _ProfileEditorDialog(profile: profile),
    );
    if (values == null || !mounted) return;
    final token = context.read<AuthState>().token;
    if (token == null) return;
    try {
      await _api.saveProfile(token, values);
      if (!mounted) return;
      _reload();
      _message('Profil kalori berhasil disimpan.');
    } catch (error) {
      if (!mounted) return;
      _message('Profil belum tersimpan: $error');
    }
  }

  Future<void> _addEntry({String? meal, bool focusBarcode = false}) async {
    if (_saveOutcomeUncertain) {
      await _reconcileUncertainSave();
      return;
    }
    final submittedDate = _dateKey;
    final values = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _EntryEditorDialog(
        date: submittedDate,
        initialMeal: meal,
        focusBarcode: focusBarcode,
      ),
    );
    if (values == null || !mounted) return;
    final token = context.read<AuthState>().token;
    if (token == null) return;
    try {
      await _api.addEntry(token, values);
      if (!mounted) return;
      _reload();
      _message('Makanan berhasil dicatat.');
    } catch (error) {
      if (!mounted) return;
      _saveOutcomeUncertain = true;
      _saveOutcomeUncertainDate = submittedDate;
      await _reconcileUncertainSave();
    }
  }

  Future<void> _editEntry(CalorieEntry entry) async {
    final values = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _EntryEditorDialog(date: _dateKey, entry: entry),
    );
    if (values == null || !mounted) return;
    final token = context.read<AuthState>().token;
    if (token == null) return;
    try {
      await _api.updateEntry(token, entry.id, values);
      if (!mounted) return;
      _reload();
      _message('Catatan makanan berhasil diperbarui.');
    } catch (error) {
      if (!mounted) return;
      _message('Perubahan belum tersimpan: $error');
    }
  }

  Future<void> _deleteEntry(CalorieEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus catatan makanan?'),
        content: Text('Catatan “${entry.name}” akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final token = context.read<AuthState>().token;
    if (token == null) return;
    try {
      await _api.deleteEntry(token, entry.id);
      if (!mounted) return;
      _reload();
      _message('Catatan makanan dihapus.');
    } catch (error) {
      if (!mounted) return;
      _message('Catatan belum terhapus: $error');
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> _reconcileUncertainSave() async {
    final date = _saveOutcomeUncertainDate ?? _dateKey;
    final future = _loadSnapshot(date: date);
    setState(() {
      _selectedDate = _dateOnlyValue(DateTime.parse(date));
      _snapshotFuture = future;
    });
    try {
      await future;
      if (!mounted) return;
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || _dateKey != date || !identical(future, _snapshotFuture)) {
        return;
      }
      setState(() {
        _saveOutcomeUncertain = false;
        _saveOutcomeUncertainDate = null;
      });
      _message(
        'Tracker refreshed for $date. Check the meal list before retrying.',
      );
    } catch (_) {
      if (mounted) {
        _message('Save status is unknown. Refresh and check before retrying.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppThemeController>();
    final token = context.watch<AuthState>().token;
    return Scaffold(
      appBar: AppBars(),
      bottomNavigationBar: BottomNavBar(currentIndex: 2),
      body: token == null
          ? _SignInRequired()
          : FutureBuilder<_CalorieSnapshot>(
              key: ValueKey(_dateKey),
              future: _snapshotFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError && !snapshot.hasData) {
                  return _LoadError(
                    message: snapshot.error.toString(),
                    onRetry: _reload,
                  );
                }
                final data = snapshot.data;
                if (data == null) {
                  return _LoadError(
                    message: 'Data kalori belum tersedia.',
                    onRetry: _reload,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    final future = _loadSnapshot();
                    setState(() {
                      _snapshotFuture = future;
                    });
                    try {
                      await future;
                    } catch (_) {
                      // FutureBuilder displays the refresh error state.
                    }
                  },
                  child: _TrackerContent(
                    date: _selectedDate,
                    profile: data.profile,
                    summary: data.summary,
                    entries: data.entries,
                    week: data.week,
                    onSelectDate: (value) =>
                        _moveDate(value.difference(_selectedDate).inDays),
                    onPreviousDate: () => _moveDate(-1),
                    onNextDate: () => _moveDate(1),
                    onPickDate: _pickDate,
                    onEditProfile: () => _editProfile(data.profile),
                    onAddEntry: (meal) => _addEntry(meal: meal),
                    onEditEntry: _editEntry,
                    onDeleteEntry: _deleteEntry,
                  ),
                );
              },
            ),
    );
  }
}

class _CalorieSnapshot {
  const _CalorieSnapshot({
    required this.profile,
    required this.summary,
    required this.entries,
    required this.week,
  });

  final CalorieProfile profile;
  final CalorieSummary summary;
  final List<CalorieEntry> entries;
  final List<CalorieDayTotal> week;
}

class _TrackerContent extends StatelessWidget {
  const _TrackerContent({
    required this.date,
    required this.profile,
    required this.summary,
    required this.entries,
    required this.week,
    required this.onSelectDate,
    required this.onPreviousDate,
    required this.onNextDate,
    required this.onPickDate,
    required this.onEditProfile,
    required this.onAddEntry,
    required this.onEditEntry,
    required this.onDeleteEntry,
  });

  final DateTime date;
  final CalorieProfile profile;
  final CalorieSummary summary;
  final List<CalorieEntry> entries;
  final List<CalorieDayTotal> week;
  final ValueChanged<DateTime> onSelectDate;
  final VoidCallback onPreviousDate;
  final VoidCallback onNextDate;
  final VoidCallback onPickDate;
  final VoidCallback onEditProfile;
  final ValueChanged<String?> onAddEntry;
  final ValueChanged<CalorieEntry> onEditEntry;
  final ValueChanged<CalorieEntry> onDeleteEntry;

  static const _meals = <(String, String, IconData, Color)>[
    ('breakfast', 'Breakfast', Icons.wb_sunny_outlined, Color(0xFFFFF2C5)),
    ('lunch', 'Lunch', Icons.wb_sunny, Color(0xFFFFEFEB)),
    ('dinner', 'Dinner', Icons.nightlight_outlined, Color(0xFFEAF2FF)),
    ('snack', 'Snack', Icons.local_cafe_outlined, Color(0xFFEAF7F0)),
  ];

  @override
  Widget build(BuildContext context) {
    final grouped = {
      for (final meal in _meals)
        meal.$1: entries.where((entry) => entry.meal == meal.$1).toList(),
    };

    final goal = (summary.goalKcal ?? profile.goalKcal?.toDouble())?.round();
    final width = MediaQuery.sizeOf(context).width;
    final horizontalPadding = width < 600
        ? 18.0
        : width < 1000
        ? 30.0
        : 44.0;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        12,
        horizontalPadding,
        28,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Calorie Tracker',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            _DateBadge(date: date, onPick: onPickDate),
          ],
        ),
        if (!profile.complete) ...[
          const SizedBox(height: 14),
          _NutritionNeedsCard(profile: profile, onEdit: onEditProfile),
        ],
        const SizedBox(height: 14),
        _WeekDateStrip(
          date: date,
          days: week,
          goalKcal: goal,
          onSelectDate: onSelectDate,
          onPreviousDate: onPreviousDate,
          onNextDate: onNextDate,
        ),
        const SizedBox(height: 14),
        _DailySummaryCard(summary: summary),
        const SizedBox(height: 14),
        _MealsCard(
          meals: _meals,
          grouped: grouped,
          totalKcal: summary.consumedKcal,
          onAddEntry: onAddEntry,
          onEditEntry: onEditEntry,
          onDeleteEntry: onDeleteEntry,
        ),
        const SizedBox(height: 14),
        _WeeklyCard(days: week, goalKcal: goal, selectedDate: date),
        if (profile.complete) ...[
          const SizedBox(height: 14),
          _NutritionNeedsCard(profile: profile, onEdit: onEditProfile),
        ],
      ],
    );
  }
}

class _DateBadge extends StatelessWidget {
  const _DateBadge({required this.date, required this.onPick});

  final DateTime date;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primarySoft,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onPick,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Text(
            _formatEnglishDate(date),
            style: TextStyle(
              color: AppColors.darkMode
                  ? AppColors.primaryDark
                  : const Color(0xFF8C6500),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _WeekDateStrip extends StatelessWidget {
  const _WeekDateStrip({
    required this.date,
    required this.days,
    required this.goalKcal,
    required this.onSelectDate,
    required this.onPreviousDate,
    required this.onNextDate,
  });

  final DateTime date;
  final List<CalorieDayTotal> days;
  final int? goalKcal;
  final ValueChanged<DateTime> onSelectDate;
  final VoidCallback onPreviousDate;
  final VoidCallback onNextDate;

  @override
  Widget build(BuildContext context) {
    final byDate = {for (final day in days) day.date: day};
    final dates = List.generate(
      7,
      (index) => _dateOnlyValue(date.subtract(Duration(days: 6 - index))),
    );
    final canGoForward = date.isBefore(_dateOnlyValue(DateTime.now()));
    return _TrackerCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous day',
            onPressed: onPreviousDate,
            icon: const Icon(Icons.chevron_left_rounded),
            color: AppColors.textSecondary,
            iconSize: 20,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 32, height: 48),
          ),
          for (final dayDate in dates)
            Expanded(
              child: _WeekDateItem(
                date: dayDate,
                selected: _isSameDate(dayDate, date),
                dayTotal: byDate[_dateOnly(dayDate)],
                goalKcal: goalKcal,
                onTap: () => onSelectDate(dayDate),
              ),
            ),
          IconButton(
            tooltip: 'Next day',
            onPressed: canGoForward ? onNextDate : null,
            icon: const Icon(Icons.chevron_right_rounded),
            color: AppColors.textSecondary,
            iconSize: 20,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 32, height: 48),
          ),
        ],
      ),
    );
  }
}

class _WeekDateItem extends StatelessWidget {
  const _WeekDateItem({
    required this.date,
    required this.selected,
    required this.dayTotal,
    required this.goalKcal,
    required this.onTap,
  });

  final DateTime date;
  final bool selected;
  final CalorieDayTotal? dayTotal;
  final int? goalKcal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final selectedPrimaryColor = AppColors.darkMode
        ? const Color(0xFF161511)
        : Colors.white;
    final selectedSecondaryColor = AppColors.darkMode
        ? const Color(0xFF66551F)
        : Colors.white70;
    final markerColor = selected
        ? AppColors.primary
        : dayTotal == null || dayTotal!.kcal == 0
        ? AppColors.border
        : goalKcal != null && dayTotal!.kcal > goalKcal!
        ? AppColors.danger
        : AppColors.success;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: selected ? AppColors.textPrimary : Colors.transparent,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          borderRadius: BorderRadius.circular(17),
          onTap: onTap,
          child: SizedBox(
            height: 66,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _weekdayLetter(date),
                  style: TextStyle(
                    color: selected
                        ? selectedSecondaryColor
                        : AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${date.day}',
                  style: TextStyle(
                    color: selected
                        ? selectedPrimaryColor
                        : AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: markerColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DailySummaryCard extends StatelessWidget {
  const _DailySummaryCard({required this.summary});

  final CalorieSummary summary;

  @override
  Widget build(BuildContext context) {
    final goal = summary.goalKcal;
    final ratio = goal == null || goal <= 0
        ? 0.0
        : (summary.consumedKcal / goal).clamp(0.0, 1.0);
    return _TrackerCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  "Today's calories",
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
              _PillLabel(
                text: goal == null
                    ? 'Set your goal'
                    : summary.overGoal
                    ? '${_formatNumber(summary.consumedKcal - goal)} over'
                    : '${_formatNumber(summary.remainingKcal ?? (goal - summary.consumedKcal))} kcal left',
                color: summary.overGoal
                    ? const Color(0xFFFFE9E5)
                    : const Color(0xFFEAF7F0),
                textColor: summary.overGoal
                    ? AppColors.danger
                    : const Color(0xFF087A49),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              SizedBox(
                width: 102,
                height: 102,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: ratio,
                        strokeWidth: 9,
                        strokeCap: StrokeCap.round,
                        backgroundColor: AppColors.border,
                        color: AppColors.primary,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _formatNumber(summary.consumedKcal),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          goal == null ? 'kcal' : 'of ${_formatNumber(goal)}',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    _MacroProgressRow(
                      label: 'Carbs',
                      consumed: summary.carbsGrams,
                      target: goal == null ? null : goal * 0.50 / 4,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 10),
                    _MacroProgressRow(
                      label: 'Protein',
                      consumed: summary.proteinGrams,
                      target: goal == null ? null : goal * 0.20 / 4,
                      color: AppColors.success,
                    ),
                    const SizedBox(height: 10),
                    _MacroProgressRow(
                      label: 'Fat',
                      consumed: summary.fatGrams,
                      target: goal == null ? null : goal * 0.30 / 9,
                      color: const Color(0xFF4387F5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MacroProgressRow extends StatelessWidget {
  const _MacroProgressRow({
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
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
              ),
            ),
            Text(
              '${_formatNumber(consumed)} / ${target == null ? '—' : _formatNumber(target!)}g',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 5,
            color: color,
            backgroundColor: AppColors.surfaceSubtle,
          ),
        ),
      ],
    );
  }
}

class _NutritionNeedsCard extends StatelessWidget {
  const _NutritionNeedsCard({required this.profile, required this.onEdit});
  final CalorieProfile profile;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return _TrackerCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Your daily needs',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onEdit,
                icon: Icon(profile.complete ? Icons.edit_outlined : Icons.add),
                label: Text(profile.complete ? 'Recalculate' : 'Set up'),
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.primarySoft,
                  foregroundColor: AppColors.darkMode
                      ? AppColors.primaryDark
                      : const Color(0xFF8C6500),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
              ),
            ],
          ),
          if (profile.complete) const SizedBox(height: 12),
          if (profile.complete)
            Row(
              children: [
                _NeedValue(label: 'BMR', value: profile.bmr),
                const SizedBox(width: 8),
                _NeedValue(label: 'TDEE', value: profile.maintenance),
                const SizedBox(width: 8),
                _NeedValue(
                  label: 'Daily target',
                  value: profile.goalKcal,
                  highlighted: true,
                ),
              ],
            )
          else
            const Text('Add your profile details to calculate daily needs.'),
        ],
      ),
    );
  }
}

class _NeedValue extends StatelessWidget {
  const _NeedValue({
    required this.label,
    required this.value,
    this.highlighted = false,
  });
  final String label;
  final int? value;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: highlighted
            ? AppColors.darkMode
                  ? AppColors.primarySoft
                  : const Color(0xFFFFFCF3)
            : AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlighted ? AppColors.primary : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: highlighted && AppColors.darkMode
                  ? AppColors.primaryDark
                  : AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value == null ? '—' : _formatNumber(value!.toDouble()),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: highlighted && AppColors.darkMode
                  ? AppColors.primaryDark
                  : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'kcal / day',
            maxLines: 1,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 9),
          ),
        ],
      ),
    ),
  );
}

class _WeeklyCard extends StatelessWidget {
  const _WeeklyCard({
    required this.days,
    required this.goalKcal,
    required this.selectedDate,
  });
  final List<CalorieDayTotal> days;
  final int? goalKcal;
  final DateTime selectedDate;

  @override
  Widget build(BuildContext context) {
    final highest = days.fold<double>(
      0,
      (maximum, day) => day.kcal > maximum ? day.kcal : maximum,
    );
    final tracked = goalKcal == null
        ? 0
        : days.where((day) => day.kcal <= goalKcal! && day.kcal > 0).length;
    final average = days.isEmpty
        ? 0.0
        : days.fold<double>(0, (sum, day) => sum + day.kcal) / days.length;
    CalorieDayTotal? selectedTotal;
    for (final day in days) {
      if (day.date == _dateOnly(selectedDate)) {
        selectedTotal = day;
        break;
      }
    }
    final over = selectedTotal == null || goalKcal == null
        ? 0.0
        : selectedTotal.kcal - goalKcal!.toDouble();
    final chartMax = highest > (goalKcal ?? 0)
        ? highest
        : (goalKcal ?? 0).toDouble();
    final goalLineY = goalKcal == null || chartMax <= 0
        ? null
        : 104.0 - ((goalKcal! / chartMax).clamp(0.0, 1.0).toDouble() * 78.0);
    return _TrackerCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'This week',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
              _PillLabel(
                text: goalKcal == null
                    ? 'Weekly intake'
                    : '✓ On track $tracked of 7 days',
                color: const Color(0xFFEAF7F0),
                textColor: const Color(0xFF087A49),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerLeft,
            child: _PillLabel(
              text:
                  'Goal ${goalKcal == null ? '—' : _formatNumber(goalKcal!.toDouble())} kcal',
              color: AppColors.surfaceSubtle,
              textColor: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 122,
            child: Stack(
              children: [
                if (goalLineY != null)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _GoalLinePainter(y: goalLineY),
                      ),
                    ),
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final day in days)
                      Expanded(
                        child: _WeekBar(
                          day: day,
                          chartMax: chartMax,
                          goalKcal: goalKcal,
                          selected: day.date == _dateOnly(selectedDate),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Avg ${_formatNumber(average)} kcal / day',
                  style: const TextStyle(fontSize: 11),
                ),
              ),
              if (goalKcal != null && over > 0)
                Text(
                  'Day +${_formatNumber(over)} over',
                  style: TextStyle(color: AppColors.danger, fontSize: 11),
                )
              else if (goalKcal != null && selectedTotal != null)
                const Text(
                  'On target',
                  style: TextStyle(color: AppColors.success, fontSize: 11),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GoalLinePainter extends CustomPainter {
  const _GoalLinePainter({required this.y});

  final double y;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFB9B4A9)
      ..strokeWidth = 1.4;
    const dashWidth = 5.0;
    const dashGap = 4.0;
    var x = 2.0;
    while (x < size.width) {
      final end = (x + dashWidth).clamp(0.0, size.width).toDouble();
      canvas.drawLine(Offset(x, y), Offset(end, y), paint);
      x += dashWidth + dashGap;
    }
  }

  @override
  bool shouldRepaint(covariant _GoalLinePainter oldDelegate) =>
      oldDelegate.y != y;
}

class _WeekBar extends StatelessWidget {
  const _WeekBar({
    required this.day,
    required this.chartMax,
    required this.goalKcal,
    required this.selected,
  });

  final CalorieDayTotal day;
  final double chartMax;
  final int? goalKcal;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final barHeight = chartMax <= 0
        ? 4.0
        : (day.kcal / chartMax * 78).clamp(4.0, 78.0);
    final color = goalKcal != null && day.kcal > goalKcal!
        ? const Color(0xFFF05A43)
        : selected
        ? AppColors.textPrimary
        : AppColors.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (goalKcal != null && day.kcal > goalKcal!)
            Text(
              '+${_formatNumber(day.kcal - goalKcal!)}',
              style: TextStyle(color: AppColors.danger, fontSize: 9),
            )
          else
            const SizedBox(height: 11),
          const Spacer(),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: barHeight,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _weekdayLetter(DateTime.tryParse(day.date) ?? DateTime.now()),
            style: TextStyle(color: AppColors.textSecondary, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _MealsCard extends StatelessWidget {
  const _MealsCard({
    required this.meals,
    required this.grouped,
    required this.totalKcal,
    required this.onAddEntry,
    required this.onEditEntry,
    required this.onDeleteEntry,
  });

  final List<(String, String, IconData, Color)> meals;
  final Map<String, List<CalorieEntry>> grouped;
  final double totalKcal;
  final ValueChanged<String?> onAddEntry;
  final ValueChanged<CalorieEntry> onEditEntry;
  final ValueChanged<CalorieEntry> onDeleteEntry;

  @override
  Widget build(BuildContext context) => _TrackerCard(
    padding: const EdgeInsets.fromLTRB(14, 14, 10, 8),
    child: Column(
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Meals today',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
            ),
            Text(
              '${_formatNumber(totalKcal)} kcal',
              style: TextStyle(
                color: AppColors.primaryDark,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Material(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(12),
          child: TextField(
            readOnly: true,
            onTap: () => onAddEntry(null),
            decoration: InputDecoration(
              hintText: 'Quick log: search a food...',
              hintStyle: const TextStyle(fontSize: 12),
              prefixIcon: const Icon(Icons.search, size: 18),
              filled: true,
              fillColor: Colors.transparent,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        const SizedBox(height: 7),
        for (var index = 0; index < meals.length; index++) ...[
          _MealRow(
            meal: meals[index],
            entries: grouped[meals[index].$1] ?? const [],
            onAdd: () => onAddEntry(meals[index].$1),
            onEditEntry: onEditEntry,
            onDeleteEntry: onDeleteEntry,
          ),
          if (index < meals.length - 1)
            Divider(height: 1, color: AppColors.border),
        ],
      ],
    ),
  );
}

class _MealRow extends StatelessWidget {
  const _MealRow({
    required this.meal,
    required this.entries,
    required this.onAdd,
    required this.onEditEntry,
    required this.onDeleteEntry,
  });

  final (String, String, IconData, Color) meal;
  final List<CalorieEntry> entries;
  final VoidCallback onAdd;
  final ValueChanged<CalorieEntry> onEditEntry;
  final ValueChanged<CalorieEntry> onDeleteEntry;

  @override
  Widget build(BuildContext context) {
    final total = entries.fold<double>(0, (sum, entry) => sum + entry.kcal);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: meal.$4,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(meal.$3, size: 19, color: _mealIconColor(meal.$1)),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meal.$2,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (entries.isEmpty)
                      Text(
                        'Nothing logged yet',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 10,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              if (entries.isNotEmpty)
                Text(
                  '${_formatNumber(total)} kcal',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                )
              else
                const SizedBox(width: 5),
              const SizedBox(width: 7),
              _RoundIconButton(
                icon: Icons.add,
                onPressed: onAdd,
                tooltip: 'Add to ${meal.$2.toLowerCase()}',
              ),
            ],
          ),
          for (final entry in entries)
            Padding(
              padding: const EdgeInsets.only(left: 48),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '- ${_formatNumber(entry.grams)}g : ${entry.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Food entry actions',
                    padding: EdgeInsets.zero,
                    iconSize: 17,
                    color: AppColors.surface,
                    surfaceTintColor: Colors.transparent,
                    elevation: 8,
                    shadowColor: const Color(0x221A170F),
                    menuPadding: const EdgeInsets.symmetric(vertical: 6),
                    constraints: const BoxConstraints(
                      minWidth: 160,
                      maxWidth: 190,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(color: AppColors.border),
                    ),
                    onSelected: (action) => action == 'edit'
                        ? onEditEntry(entry)
                        : onDeleteEntry(entry),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'edit',
                        height: 46,
                        child: Row(
                          children: [
                            Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: AppColors.primaryDark,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Edit',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        height: 46,
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: AppColors.danger,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Delete',
                              style: TextStyle(
                                color: AppColors.danger,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 2),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onPressed,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 34,
    height: 34,
    child: IconButton.filledTonal(
      tooltip: tooltip,
      onPressed: onPressed,
      padding: EdgeInsets.zero,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surfaceSubtle,
        foregroundColor: AppColors.textPrimary,
      ),
      icon: Icon(icon, size: 18),
    ),
  );
}

class _PillLabel extends StatelessWidget {
  const _PillLabel({
    required this.text,
    required this.color,
    required this.textColor,
  });

  final String text;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: textColor,
        fontSize: 10,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _TrackerCard extends StatelessWidget {
  const _TrackerCard({required this.child, required this.padding});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppColors.border),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D1A170F),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: child,
  );
}

Color _mealIconColor(String meal) => switch (meal) {
  'breakfast' => const Color(0xFF9B7000),
  'lunch' => const Color(0xFFD54B34),
  'dinner' => const Color(0xFF3576DC),
  _ => const Color(0xFF168257),
};

bool _isSameDate(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;

String _weekdayLetter(DateTime date) =>
    const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][date.weekday - 1];

String _formatEnglishDate(DateTime date) {
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${weekdays[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} ${date.year}';
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 40),
          const SizedBox(height: 12),
          const Text('Data kalori gagal dimuat.'),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    ),
  );
}

class _SignInRequired extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(24),
      child: Text('Masuk ke akun untuk melihat dan mencatat asupan kalori.'),
    ),
  );
}

class _ProfileEditorDialog extends StatefulWidget {
  const _ProfileEditorDialog({required this.profile});
  final CalorieProfile profile;

  @override
  State<_ProfileEditorDialog> createState() => _ProfileEditorDialogState();
}

class _ProfileEditorDialogState extends State<_ProfileEditorDialog> {
  late final TextEditingController _height = TextEditingController(
    text: widget.profile.heightCm?.toString() ?? '',
  );
  late final TextEditingController _weight = TextEditingController(
    text: widget.profile.weightKg?.toString() ?? '',
  );
  late String? _sex = _validChoice(widget.profile.sex, const [
    'male',
    'female',
  ]);
  late String? _activity = _validChoice(widget.profile.activityLevel, const [
    'sedentary',
    'light',
    'moderate',
    'active',
  ]);
  late String? _goal = _validChoice(widget.profile.goal, const [
    'lose_025',
    'lose_05',
    'maintain',
    'gain_025',
  ]);
  DateTime? _birthDate;
  String? _error;

  @override
  void initState() {
    super.initState();
    _birthDate = DateTime.tryParse(widget.profile.birthDate);
  }

  @override
  void dispose() {
    _height.dispose();
    _weight.dispose();
    super.dispose();
  }

  Future<void> _chooseBirthDate() async {
    final today = _dateOnlyValue(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate:
          _birthDate ?? DateTime(today.year - 20, today.month, today.day),
      firstDate: DateTime(today.year - 200),
      lastDate: today.subtract(const Duration(days: 1)),
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  void _save() {
    final height = double.tryParse(_height.text.replaceAll(',', '.'));
    final weight = double.tryParse(_weight.text.replaceAll(',', '.'));
    if (_sex == null ||
        _activity == null ||
        _goal == null ||
        _birthDate == null) {
      setState(() => _error = 'Complete all profile selections.');
      return;
    }
    if (height == null || height < 50 || height > 260) {
      setState(() => _error = 'Height must be between 50–260 cm.');
      return;
    }
    if (weight == null || weight < 20 || weight > 500) {
      setState(() => _error = 'Weight must be between 20–500 kg.');
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'sex': _sex,
      'birth_date': _dateOnly(_birthDate!),
      'height_cm': height,
      'weight_kg': weight,
      'activity_level': _activity,
      'goal': _goal,
    });
  }

  Widget _sectionHeading(IconData icon, String title, String subtitle) => Row(
    children: [
      Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, color: AppColors.primaryDark, size: 19),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _choiceCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) => Material(
    color: selected ? AppColors.primarySoft : AppColors.surface,
    borderRadius: BorderRadius.circular(15),
    child: InkWell(
      borderRadius: BorderRadius.circular(15),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 68),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: selected ? AppColors.primaryDark : AppColors.textSecondary,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 9,
                        height: 1.15,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 4),
              const Icon(
                Icons.check_circle,
                color: Color(0xFFB38300),
                size: 16,
              ),
            ],
          ],
        ),
      ),
    ),
  );

  Widget _choiceGrid(
    List<({String value, String title, String subtitle, IconData icon})>
    options,
    String? selectedValue,
    ValueChanged<String> onSelected,
  ) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth - 9) / 2;
      return Wrap(
        spacing: 9,
        runSpacing: 9,
        children: [
          for (final option in options)
            SizedBox(
              width: width,
              child: _choiceCard(
                icon: option.icon,
                title: option.title,
                subtitle: option.subtitle,
                selected: selectedValue == option.value,
                onTap: () => onSelected(option.value),
              ),
            ),
        ],
      );
    },
  );

  Widget _measurementField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required String unit,
    required IconData icon,
  }) => TextField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 19),
      suffixText: unit,
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
    backgroundColor: Colors.transparent,
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: 500,
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x221A170F),
              blurRadius: 24,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      Icons.local_fire_department_rounded,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Set your calorie needs',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'A few details help us set a better target.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: AppColors.border),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Form(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _sectionHeading(
                        Icons.person_outline_rounded,
                        'About you',
                        'Choose the options that fit you.',
                      ),
                      const SizedBox(height: 11),
                      Row(
                        children: [
                          Expanded(
                            child: _choiceCard(
                              icon: Icons.female_rounded,
                              title: 'Female',
                              subtitle: '',
                              selected: _sex == 'female',
                              onTap: () => setState(() => _sex = 'female'),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: _choiceCard(
                              icon: Icons.male_rounded,
                              title: 'Male',
                              subtitle: '',
                              selected: _sex == 'male',
                              onTap: () => setState(() => _sex = 'male'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Material(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(15),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(15),
                          onTap: _chooseBirthDate,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.cake_outlined,
                                  color: AppColors.primaryDark,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Date of birth',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _birthDate == null
                                            ? 'Select your date of birth'
                                            : _formatDate(_birthDate!),
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.calendar_month_outlined,
                                  size: 18,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          Expanded(
                            child: _measurementField(
                              controller: _height,
                              label: 'Height',
                              hint: 'e.g. 165',
                              unit: 'cm',
                              icon: Icons.height_rounded,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: _measurementField(
                              controller: _weight,
                              label: 'Weight',
                              hint: 'e.g. 60',
                              unit: 'kg',
                              icon: Icons.monitor_weight_outlined,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _sectionHeading(
                        Icons.directions_walk_rounded,
                        'Daily activity',
                        'Choose the level that best describes you.',
                      ),
                      const SizedBox(height: 11),
                      _choiceGrid(
                        const [
                          (
                            value: 'sedentary',
                            title: 'Sedentary',
                            subtitle: 'Mostly sitting',
                            icon: Icons.chair_alt_outlined,
                          ),
                          (
                            value: 'light',
                            title: 'Light',
                            subtitle: 'Walking or light exercise',
                            icon: Icons.directions_walk_rounded,
                          ),
                          (
                            value: 'moderate',
                            title: 'Moderate',
                            subtitle: 'Active a few days a week',
                            icon: Icons.directions_bike_rounded,
                          ),
                          (
                            value: 'active',
                            title: 'Very active',
                            subtitle: 'Frequent exercise or active work',
                            icon: Icons.fitness_center_rounded,
                          ),
                        ],
                        _activity,
                        (value) => setState(() => _activity = value),
                      ),
                      const SizedBox(height: 18),
                      _sectionHeading(
                        Icons.flag_outlined,
                        'Your goal',
                        'Choose the weight change you want.',
                      ),
                      const SizedBox(height: 11),
                      _choiceGrid(
                        const [
                          (
                            value: 'lose_05',
                            title: 'Lose 0.5 kg/week',
                            subtitle: 'Faster',
                            icon: Icons.trending_down_rounded,
                          ),
                          (
                            value: 'lose_025',
                            title: 'Lose 0.25 kg/week',
                            subtitle: 'Gradual',
                            icon: Icons.south_east_rounded,
                          ),
                          (
                            value: 'maintain',
                            title: 'Maintain weight',
                            subtitle: 'Stay as you are',
                            icon: Icons.balance_rounded,
                          ),
                          (
                            value: 'gain_025',
                            title: 'Gain 0.25 kg/week',
                            subtitle: 'Gradual',
                            icon: Icons.trending_up_rounded,
                          ),
                        ],
                        _goal,
                        (value) => setState(() => _goal = value),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.dangerSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                color: AppColors.danger,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _error!,
                                  style: TextStyle(
                                    color: AppColors.danger,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'You can change this anytime.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 6),
                  FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Save'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.textPrimary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _EntryEditorDialog extends StatefulWidget {
  const _EntryEditorDialog({
    required this.date,
    this.entry,
    this.initialMeal,
    this.focusBarcode = false,
  });
  final String date;
  final CalorieEntry? entry;
  final String? initialMeal;
  final bool focusBarcode;

  @override
  State<_EntryEditorDialog> createState() => _EntryEditorDialogState();
}

class _EntryEditorDialogState extends State<_EntryEditorDialog> {
  static const _mealOptions = <(String, String, IconData)>[
    ('breakfast', 'Breakfast', Icons.wb_sunny_outlined),
    ('lunch', 'Lunch', Icons.wb_sunny_rounded),
    ('dinner', 'Dinner', Icons.nightlight_outlined),
    ('snack', 'Snack', Icons.local_cafe_outlined),
  ];

  final _api = CalorieApiClient();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _query = TextEditingController();
  late final TextEditingController _barcode = TextEditingController();
  final _barcodeFocusNode = FocusNode();
  late final TextEditingController _name = TextEditingController(
    text: widget.entry?.name ?? '',
  );
  late final TextEditingController _brand = TextEditingController(
    text: widget.entry?.brand ?? '',
  );
  late final TextEditingController _grams = TextEditingController(
    text: widget.entry?.grams.toString() ?? '100',
  );
  late final TextEditingController _kcal = TextEditingController(
    text: widget.entry?.kcal100g.toString() ?? '',
  );
  late final TextEditingController _protein = TextEditingController(
    text: widget.entry?.protein100g?.toString() ?? '',
  );
  late final TextEditingController _carbs = TextEditingController(
    text: widget.entry?.carbs100g?.toString() ?? '',
  );
  late final TextEditingController _fat = TextEditingController(
    text: widget.entry?.fat100g?.toString() ?? '',
  );
  late String _meal;
  String _nutriscore = '';
  String _selectedCode = '';
  List<CalorieFood> _results = const [];
  bool _searching = false;
  String? _searchError;
  String? _error;

  double? get _portionKcal {
    final grams = _parseNumber(_grams);
    final kcalPer100g = _parseNumber(_kcal);
    if (grams == null || kcalPer100g == null) return null;
    return grams * kcalPer100g / 100;
  }

  @override
  void initState() {
    super.initState();
    _meal = widget.entry?.meal ?? widget.initialMeal ?? _suggestedMeal();
    _selectedCode = widget.entry?.offCode ?? '';
    _nutriscore = widget.entry?.nutriscore ?? '';
    if (widget.focusBarcode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _barcodeFocusNode.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _query,
      _barcode,
      _name,
      _brand,
      _grams,
      _kcal,
      _protein,
      _carbs,
      _fat,
    ]) {
      controller.dispose();
    }
    _barcodeFocusNode.dispose();
    super.dispose();
  }

  String? get _token => context.read<AuthState>().token;

  Future<void> _search() async {
    final query = _query.text.trim();
    if (query.length < 2) {
      setState(() => _searchError = 'Enter at least 2 characters to search.');
      return;
    }
    final token = _token;
    if (token == null) return;
    setState(() {
      _searching = true;
      _searchError = null;
      _results = const [];
    });
    try {
      final results = await _api.searchFoods(token, query);
      if (!mounted) return;
      setState(() => _results = results);
      if (results.isEmpty) {
        setState(
          () =>
              _searchError = 'No foods found. Enter the food details manually.',
        );
      }
    } catch (error) {
      if (mounted) setState(() => _searchError = error.toString());
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _lookupBarcode() async {
    final code = _barcode.text.trim();
    if (code.length < 8 || code.length > 14 || int.tryParse(code) == null) {
      setState(() => _searchError = 'Barcode must contain 8–14 digits.');
      return;
    }
    final token = _token;
    if (token == null) return;
    setState(() {
      _searching = true;
      _searchError = null;
    });
    try {
      final food = await _api.getFoodByBarcode(token, code);
      if (!mounted) return;
      _selectFood(food);
      setState(() => _results = [food]);
    } catch (error) {
      if (mounted) setState(() => _searchError = error.toString());
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _selectFood(CalorieFood food) {
    _name.text = food.name;
    _brand.text = food.brand;
    _kcal.text = food.kcal100g?.toString() ?? '';
    _protein.text = food.protein100g?.toString() ?? '';
    _carbs.text = food.carbs100g?.toString() ?? '';
    _fat.text = food.fat100g?.toString() ?? '';
    _nutriscore = food.nutriscore;
    _selectedCode = food.code;
    if (food.servingG != null && food.servingG! > 0) {
      _grams.text = food.servingG!.toString();
    }
    setState(() => _error = null);
  }

  double? _parseNumber(TextEditingController controller) {
    final value = controller.text.trim().replaceAll(',', '.');
    if (value.isEmpty) return null;
    return double.tryParse(value);
  }

  void _adjustGrams(int amount) {
    final current = _parseNumber(_grams) ?? 100;
    final next = (current + amount).clamp(1, 5000).round();
    _grams.value = TextEditingValue(
      text: '$next',
      selection: TextSelection.collapsed(offset: '$next'.length),
    );
    setState(() {});
  }

  Widget _sectionHeading(IconData icon, String title, String subtitle) => Row(
    children: [
      Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, size: 18, color: AppColors.primaryDark),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 10),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _mealPicker() => Wrap(
    spacing: 7,
    runSpacing: 2,
    children: [
      for (final option in _mealOptions)
        ChoiceChip(
          selected: _meal == option.$1,
          showCheckmark: false,
          avatar: Icon(
            option.$3,
            size: 16,
            color: _meal == option.$1
                ? _mealIconColor(option.$1)
                : AppColors.textSecondary,
          ),
          label: Text(option.$2),
          labelStyle: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 11,
            fontWeight: _meal == option.$1 ? FontWeight.w700 : FontWeight.w500,
          ),
          selectedColor: AppColors.primarySoft,
          backgroundColor: AppColors.surfaceSubtle,
          side: BorderSide(
            color: _meal == option.$1 ? AppColors.primary : AppColors.border,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onSelected: (_) => setState(() => _meal = option.$1),
        ),
    ],
  );

  Widget _foodSearchPanel() => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: AppColors.surfaceSubtle,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeading(
          Icons.search_rounded,
          'Search foods',
          'Select a result or enter the details below.',
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _query,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: _entryInputDecoration(
                  hintText: 'e.g. fried rice',
                  prefixIcon: Icons.restaurant_rounded,
                  fillColor: AppColors.surface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 48,
              width: 48,
              child: FilledButton(
                onPressed: _searching ? null : _search,
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Icon(Icons.search_rounded),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _barcode,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _lookupBarcode(),
                decoration: _entryInputDecoration(
                  hintText: 'Enter barcode',
                  prefixIcon: Icons.qr_code_2_rounded,
                  fillColor: AppColors.surface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 48,
              child: FilledButton.tonalIcon(
                onPressed: _searching ? null : _lookupBarcode,
                icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                label: const Text('Search'),
                style: FilledButton.styleFrom(
                  foregroundColor: const Color(0xFF8C6500),
                  backgroundColor: AppColors.primarySoft,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_searching) ...[
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: const LinearProgressIndicator(minHeight: 3),
          ),
        ],
        if (_searchError != null) ...[
          const SizedBox(height: 9),
          _entryNotice(
            icon: Icons.info_outline_rounded,
            message: _searchError!,
            color: AppColors.danger,
            background: AppColors.dangerSoft,
          ),
        ],
        if (_results.isNotEmpty) ...[
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 170),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _results.length,
              separatorBuilder: (_, _) => const SizedBox(height: 5),
              itemBuilder: (context, index) {
                final food = _results[index];
                final selected =
                    food.code.isNotEmpty && food.code == _selectedCode;
                return Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(13),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(13),
                    onTap: () => _selectFood(food),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            selected
                                ? Icons.check_circle_rounded
                                : Icons.restaurant_rounded,
                            size: 19,
                            color: selected
                                ? AppColors.success
                                : AppColors.primaryDark,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  food.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${food.brand.isEmpty ? 'Food' : food.brand} · '
                                  '${food.kcal100g == null ? 'calories unavailable' : '${_formatNumber(food.kcal100g!)} kcal/100 g'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (selected)
                            const Text(
                              'Selected',
                              style: TextStyle(
                                color: AppColors.success,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    ),
  );

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final grams = _parseNumber(_grams)!;
    final kcal = _parseNumber(_kcal)!;
    Navigator.pop(context, <String, dynamic>{
      'date': widget.date,
      'meal': _meal,
      'name': _name.text.trim(),
      'brand': _brand.text.trim(),
      'off_code': _selectedCode,
      'grams': grams,
      'kcal_100g': kcal,
      'protein_100g': _parseNumber(_protein),
      'carbs_100g': _parseNumber(_carbs),
      'fat_100g': _parseNumber(_fat),
      'nutriscore': _nutriscore,
    });
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.entry != null;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 500,
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x221A170F),
                blurRadius: 24,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 10, 12),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          editing
                              ? Icons.edit_note_rounded
                              : Icons.restaurant_menu_rounded,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              editing ? 'Edit food entry' : 'Log food',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              editing
                                  ? 'Adjust the portion and details.'
                                  : 'Search for food or enter its details.',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: AppColors.border),
                Expanded(
                  child: Form(
                    key: _formKey,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(18, 15, 18, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!editing) ...[
                            _foodSearchPanel(),
                            const SizedBox(height: 18),
                          ],
                          _sectionHeading(
                            Icons.wb_sunny_outlined,
                            'Meal',
                            'Choose the meal that fits best.',
                          ),
                          const SizedBox(height: 8),
                          _mealPicker(),
                          const SizedBox(height: 16),
                          _sectionHeading(
                            Icons.restaurant_rounded,
                            editing ? 'Food details' : 'Enter food details',
                            'Portion and calories are used to calculate the total.',
                          ),
                          const SizedBox(height: 3),
                          _validatedTextField(
                            _name,
                            'Food name',
                            hintText: 'e.g. fried rice',
                            prefixIcon: Icons.lunch_dining_outlined,
                            minLength: 5,
                          ),
                          _validatedTextField(
                            _brand,
                            'Brand (optional)',
                            hintText: 'Leave blank if not applicable',
                            prefixIcon: Icons.sell_outlined,
                            required: false,
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _validatedNumberField(
                                  _grams,
                                  'Portion',
                                  hintText: '100',
                                  prefixIcon: Icons.scale_outlined,
                                  suffixText: 'g',
                                  minimum: 1,
                                  maximum: 5000,
                                  onChanged: (_) => setState(() {}),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Container(
                                  height: 56,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceSubtle,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Subtract 25 grams',
                                        onPressed: () => _adjustGrams(-25),
                                        visualDensity: VisualDensity.compact,
                                        icon: const Icon(
                                          Icons.remove_rounded,
                                          size: 18,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Add 25 grams',
                                        onPressed: () => _adjustGrams(25),
                                        visualDensity: VisualDensity.compact,
                                        icon: const Icon(
                                          Icons.add_rounded,
                                          size: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          _validatedNumberField(
                            _kcal,
                            'Calories per 100 g',
                            hintText: 'e.g. 165',
                            prefixIcon: Icons.local_fire_department_outlined,
                            suffixText: 'kcal',
                            minimum: 0,
                            maximum: 900,
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.local_fire_department_rounded,
                                  color: AppColors.primaryDark,
                                  size: 20,
                                ),
                                const SizedBox(width: 9),
                                const Expanded(
                                  child: Text(
                                    'Estimated calories for this portion',
                                    style: TextStyle(
                                      color: Color(0xFF6E5A2B),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  _portionKcal == null
                                      ? '— kcal'
                                      : '${_formatNumber(_portionKcal!)} kcal',
                                  style: const TextStyle(
                                    color: Color(0xFF6E4D00),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          _sectionHeading(
                            Icons.pie_chart_outline_rounded,
                            'Additional nutrition',
                            'Values per 100 g · all optional.',
                          ),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final columns = constraints.maxWidth >= 390
                                  ? 3
                                  : 2;
                              final spacing = 8.0;
                              final fieldWidth =
                                  (constraints.maxWidth -
                                      spacing * (columns - 1)) /
                                  columns;
                              return Wrap(
                                spacing: spacing,
                                runSpacing: 0,
                                children: [
                                  SizedBox(
                                    width: fieldWidth,
                                    child: _validatedNumberField(
                                      _protein,
                                      'Protein (g)',
                                      required: false,
                                      maximum: 100,
                                    ),
                                  ),
                                  SizedBox(
                                    width: fieldWidth,
                                    child: _validatedNumberField(
                                      _carbs,
                                      'Carbs (g)',
                                      required: false,
                                      maximum: 100,
                                    ),
                                  ),
                                  SizedBox(
                                    width: fieldWidth,
                                    child: _validatedNumberField(
                                      _fat,
                                      'Fat (g)',
                                      required: false,
                                      maximum: 100,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            _entryNotice(
                              icon: Icons.info_outline_rounded,
                              message: _error!,
                              color: AppColors.danger,
                              background: AppColors.dangerSoft,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                Divider(height: 1, color: AppColors.border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'You can change this anytime.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 10,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 6),
                      FilledButton.icon(
                        onPressed: _save,
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: const Text('Save'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.textPrimary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget _validatedTextField(
  TextEditingController controller,
  String label, {
  bool required = true,
  int minLength = 1,
  String? hintText,
  IconData? prefixIcon,
}) => Padding(
  padding: const EdgeInsets.only(top: 10),
  child: TextFormField(
    controller: controller,
    decoration: _entryInputDecoration(
      labelText: label,
      hintText: hintText,
      prefixIcon: prefixIcon,
    ),
    validator: (value) {
      final text = value?.trim() ?? '';
      if (!required && text.isEmpty) return null;
      if (text.length < minLength || text.length > 200) {
        return 'Enter between $minLength and 200 characters.';
      }
      return null;
    },
  ),
);

Widget _validatedNumberField(
  TextEditingController controller,
  String label, {
  bool required = true,
  double minimum = 0,
  double maximum = 5000,
  String? hintText,
  String? suffixText,
  IconData? prefixIcon,
  ValueChanged<String>? onChanged,
}) => Padding(
  padding: const EdgeInsets.only(top: 10),
  child: TextFormField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    onChanged: onChanged,
    decoration: _entryInputDecoration(
      labelText: label,
      hintText: hintText,
      suffixText: suffixText,
      prefixIcon: prefixIcon,
    ),
    validator: (value) {
      final text = value?.trim() ?? '';
      if (!required && text.isEmpty) return null;
      final normalized = text.replaceAll(',', '.');
      final number = double.tryParse(normalized);
      if (number == null || number < minimum || number > maximum) {
        return 'Enter a number between $minimum and $maximum.';
      }
      return null;
    },
  ),
);

InputDecoration _entryInputDecoration({
  String? labelText,
  String? hintText,
  String? suffixText,
  IconData? prefixIcon,
  Color? fillColor,
}) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: AppColors.border),
  );
  return InputDecoration(
    labelText: labelText,
    hintText: hintText,
    suffixText: suffixText,
    prefixIcon: prefixIcon == null
        ? null
        : Icon(prefixIcon, size: 18, color: AppColors.textSecondary),
    filled: true,
    fillColor: fillColor ?? AppColors.surfaceSubtle,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: border,
    enabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
    ),
  );
}

Widget _entryNotice({
  required IconData icon,
  required String message,
  required Color color,
  required Color background,
}) => Container(
  padding: const EdgeInsets.all(10),
  decoration: BoxDecoration(
    color: background,
    borderRadius: BorderRadius.circular(13),
  ),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: color, size: 18),
      const SizedBox(width: 8),
      Expanded(
        child: Text(message, style: TextStyle(color: color, fontSize: 11)),
      ),
    ],
  ),
);

String? _validChoice(String value, List<String> choices) =>
    choices.contains(value) ? value : null;

String _suggestedMeal() {
  final hour = DateTime.now().hour;
  if (hour >= 5 && hour < 11) return 'breakfast';
  if (hour >= 11 && hour < 16) return 'lunch';
  if (hour >= 16 && hour < 22) return 'dinner';
  return 'snack';
}

DateTime _dateOnlyValue(DateTime value) =>
    DateTime(value.year, value.month, value.day);

String _dateOnly(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-'
    '${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';

String _formatDate(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/'
    '${value.month.toString().padLeft(2, '0')}/${value.year}';

String _formatNumber(double value) =>
    value % 1 == 0 ? value.toStringAsFixed(0) : value.toStringAsFixed(1);
