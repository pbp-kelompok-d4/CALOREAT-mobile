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
  });

  final String? initialMeal;
  final bool initialBarcodeLookup;

  @override
  State<CaloriePage> createState() => _CaloriePageState();
}

class _CaloriePageState extends State<CaloriePage> {
  final _api = CalorieApiClient();
  late DateTime _selectedDate;
  late Future<_CalorieSnapshot> _snapshotFuture;
  late bool _pendingInitialEntry;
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
    if (_pendingInitialEntry) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openInitialEntryWhenLoaded();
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
    final token = context.watch<AuthState>().token;
    return Scaffold(
      appBar: const AppBars(),
      bottomNavigationBar: const BottomNavBar(currentIndex: 2),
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
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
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
            const SizedBox(height: 14),
            _WeekDateStrip(
              date: date,
              days: week,
              goalKcal: goal,
              onSelectDate: onSelectDate,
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
            const SizedBox(height: 14),
            _NutritionNeedsCard(profile: profile, onEdit: onEditProfile),
          ],
        ),
      ),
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
            style: const TextStyle(
              color: Color(0xFF8C6500),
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
  });

  final DateTime date;
  final List<CalorieDayTotal> days;
  final int? goalKcal;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final byDate = {for (final day in days) day.date: day};
    final dates = List.generate(
      7,
      (index) => _dateOnlyValue(date.subtract(Duration(days: 6 - index))),
    );
    return _TrackerCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        children: [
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
                    color: selected ? Colors.white70 : AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${date.day}',
                  style: TextStyle(
                    color: selected ? Colors.white : AppColors.textPrimary,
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
                          style: const TextStyle(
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
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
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
                  foregroundColor: const Color(0xFF8C6500),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
              ),
            ],
          ),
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
        color: highlighted ? const Color(0xFFFFFCF3) : AppColors.surfaceSubtle,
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
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value == null ? '—' : _formatNumber(value!.toDouble()),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 3),
          const Text(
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
            child: Row(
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
                  style: const TextStyle(color: AppColors.danger, fontSize: 11),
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
              style: const TextStyle(color: AppColors.danger, fontSize: 9),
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
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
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
              style: const TextStyle(
                color: Color(0xFF946900),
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
            const Divider(height: 1, color: AppColors.border),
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
    final foodNames = entries.map((entry) => entry.name).join(', ');
    return Column(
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
                  Text(
                    foodNames.isEmpty ? 'Nothing logged yet' : foodNames,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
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
                    '${_formatNumber(entry.grams)} g${entry.brand.isEmpty ? '' : ' · ${entry.brand}'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Food entry actions',
                  padding: EdgeInsets.zero,
                  iconSize: 17,
                  onSelected: (action) => action == 'edit'
                      ? onEditEntry(entry)
                      : onDeleteEntry(entry),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
      ],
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
      setState(() => _error = 'Lengkapi semua pilihan profil.');
      return;
    }
    if (height == null || height < 50 || height > 260) {
      setState(() => _error = 'Tinggi harus antara 50–260 cm.');
      return;
    }
    if (weight == null || weight < 20 || weight > 500) {
      setState(() => _error = 'Berat harus antara 20–500 kg.');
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

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Profil kebutuhan kalori'),
    content: SizedBox(
      width: 440,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _sex,
              decoration: const InputDecoration(labelText: 'Jenis kelamin'),
              items: const [
                DropdownMenuItem(value: 'female', child: Text('Perempuan')),
                DropdownMenuItem(value: 'male', child: Text('Laki-laki')),
              ],
              onChanged: (value) => setState(() => _sex = value),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _chooseBirthDate,
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(
                _birthDate == null
                    ? 'Pilih tanggal lahir'
                    : 'Lahir · ${_formatDate(_birthDate!)}',
              ),
            ),
            _numberField(_height, 'Tinggi (cm)'),
            _numberField(_weight, 'Berat (kg)'),
            DropdownButtonFormField<String>(
              initialValue: _activity,
              decoration: const InputDecoration(labelText: 'Tingkat aktivitas'),
              items: const [
                DropdownMenuItem(
                  value: 'sedentary',
                  child: Text('Jarang bergerak'),
                ),
                DropdownMenuItem(
                  value: 'light',
                  child: Text('Aktivitas ringan'),
                ),
                DropdownMenuItem(
                  value: 'moderate',
                  child: Text('Aktivitas sedang'),
                ),
                DropdownMenuItem(value: 'active', child: Text('Aktif')),
              ],
              onChanged: (value) => setState(() => _activity = value),
            ),
            DropdownButtonFormField<String>(
              initialValue: _goal,
              decoration: const InputDecoration(
                labelText: 'Tujuan berat badan',
              ),
              items: const [
                DropdownMenuItem(
                  value: 'lose_05',
                  child: Text('Turun 0,5 kg/minggu'),
                ),
                DropdownMenuItem(
                  value: 'lose_025',
                  child: Text('Turun 0,25 kg/minggu'),
                ),
                DropdownMenuItem(
                  value: 'maintain',
                  child: Text('Mempertahankan berat'),
                ),
                DropdownMenuItem(
                  value: 'gain_025',
                  child: Text('Naik 0,25 kg/minggu'),
                ),
              ],
              onChanged: (value) => setState(() => _goal = value),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(onPressed: _save, child: const Text('Simpan')),
    ],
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
      setState(() => _searchError = 'Ketik minimal 2 karakter untuk mencari.');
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
          () => _searchError =
              'Makanan tidak ditemukan. Isi data makanan secara manual.',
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
      setState(() => _searchError = 'Barcode harus berisi 8–14 angka.');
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
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 520,
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      editing ? 'Ubah catatan makanan' : 'Catat makanan',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!editing) ...[
                          TextField(
                            controller: _query,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) => _search(),
                            decoration: InputDecoration(
                              labelText: 'Cari makanan',
                              suffixIcon: IconButton(
                                onPressed: _searching ? null : _search,
                                icon: const Icon(Icons.search),
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _barcode,
                                  focusNode: _barcodeFocusNode,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Atau masukkan barcode',
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Cari barcode',
                                onPressed: _searching ? null : _lookupBarcode,
                                icon: const Icon(Icons.qr_code_scanner),
                              ),
                            ],
                          ),
                          if (_searching)
                            const Padding(
                              padding: EdgeInsets.all(10),
                              child: LinearProgressIndicator(),
                            ),
                          if (_searchError != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                _searchError!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          if (_results.isNotEmpty)
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 160),
                              child: ListView.builder(
                                shrinkWrap: true,
                                itemCount: _results.length,
                                itemBuilder: (context, index) {
                                  final food = _results[index];
                                  return ListTile(
                                    dense: true,
                                    title: Text(
                                      food.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: Text(
                                      '${food.brand.isEmpty ? 'Makanan' : food.brand} · '
                                      '${food.kcal100g == null ? 'kalori tidak tersedia' : '${_formatNumber(food.kcal100g!)} kcal/100 g'}',
                                    ),
                                    onTap: () => _selectFood(food),
                                  );
                                },
                              ),
                            ),
                          const Divider(height: 24),
                        ],
                        DropdownButtonFormField<String>(
                          initialValue: _meal,
                          decoration: const InputDecoration(
                            labelText: 'Waktu makan',
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'breakfast',
                              child: Text('Sarapan'),
                            ),
                            DropdownMenuItem(
                              value: 'lunch',
                              child: Text('Makan siang'),
                            ),
                            DropdownMenuItem(
                              value: 'dinner',
                              child: Text('Makan malam'),
                            ),
                            DropdownMenuItem(
                              value: 'snack',
                              child: Text('Camilan'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) setState(() => _meal = value);
                          },
                        ),
                        _validatedTextField(
                          _name,
                          'Nama makanan',
                          minLength: 5,
                        ),
                        _validatedTextField(
                          _brand,
                          'Merek (opsional)',
                          required: false,
                        ),
                        _validatedNumberField(
                          _grams,
                          'Porsi (gram)',
                          minimum: 1,
                          maximum: 5000,
                        ),
                        _validatedNumberField(
                          _kcal,
                          'Kalori per 100 g',
                          minimum: 0,
                          maximum: 900,
                        ),
                        _validatedNumberField(
                          _protein,
                          'Protein per 100 g (opsional)',
                          required: false,
                          maximum: 100,
                        ),
                        _validatedNumberField(
                          _carbs,
                          'Karbohidrat per 100 g (opsional)',
                          required: false,
                          maximum: 100,
                        ),
                        _validatedNumberField(
                          _fat,
                          'Lemak per 100 g (opsional)',
                          required: false,
                          maximum: 100,
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _save,
                    child: Text(editing ? 'Simpan perubahan' : 'Simpan'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _numberField(TextEditingController controller, String label) => Padding(
  padding: const EdgeInsets.only(top: 10),
  child: TextField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(labelText: label),
  ),
);

Widget _validatedTextField(
  TextEditingController controller,
  String label, {
  bool required = true,
  int minLength = 1,
}) => Padding(
  padding: const EdgeInsets.only(top: 10),
  child: TextFormField(
    controller: controller,
    decoration: InputDecoration(labelText: label),
    validator: (value) {
      final text = value?.trim() ?? '';
      if (!required && text.isEmpty) return null;
      if (text.length < minLength || text.length > 200) {
        return 'Isi antara $minLength–200 karakter.';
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
}) => Padding(
  padding: const EdgeInsets.only(top: 10),
  child: TextFormField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(labelText: label),
    validator: (value) {
      final text = value?.trim() ?? '';
      if (!required && text.isEmpty) return null;
      final normalized = text.replaceAll(',', '.');
      final number = double.tryParse(normalized);
      if (number == null || number < minimum || number > maximum) {
        return 'Masukkan angka $minimum–$maximum.';
      }
      return null;
    },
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
