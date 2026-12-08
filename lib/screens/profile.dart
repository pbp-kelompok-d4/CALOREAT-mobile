import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/models/calorie_models.dart';
import 'package:caloreat_mobile/models/user.dart';
import 'package:caloreat_mobile/screens/auth.dart';
import 'package:caloreat_mobile/screens/calorie.dart';
import 'package:caloreat_mobile/screens/reviews/reviews.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:caloreat_mobile/services/calorie_api_client.dart';
import 'package:caloreat_mobile/widgets/user_avatar.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final User? _user;
  late Future<_ProfileStats> _statsFuture;
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    _user = context.read<AuthState>().user;
    _statsFuture = _loadStats();
  }

  Future<_ProfileStats> _loadStats() async {
    final token = context.read<AuthState>().token;
    if (token == null || token.isEmpty) {
      throw const CalorieApiException(
        401,
        'Please log in to view your profile.',
      );
    }
    final now = DateTime.now();
    final today = _dateKey(now);
    final api = context.read<CalorieApiClient>();
    final results = await Future.wait<Object>([
      api.getProfile(token),
      api.getEntries(token, today),
      api.getWeekSummary(token, today),
    ]);
    return _ProfileStats(
      calorieProfile: results[0] as CalorieProfile,
      todayEntries: results[1] as List<CalorieEntry>,
      week: results[2] as List<CalorieDayTotal>,
    );
  }

  String _dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Future<void> _openCalorieSettings() =>
      _openCaloriePage(openProfileEditor: true);

  Future<void> _openCalorieTracker() =>
      _openCaloriePage(openProfileEditor: false);

  Future<void> _openCaloriePage({required bool openProfileEditor}) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            CaloriePage(openProfileEditorOnStart: openProfileEditor),
      ),
    );
    if (!mounted) return;
    setState(() => _statsFuture = _loadStats());
  }

  Future<void> _showPersonalDetails() async {
    _ProfileStats? stats;
    try {
      stats = await _statsFuture;
    } catch (_) {
      // Account details remain available even if nutrition data is offline.
    }
    if (!mounted) return;
    final profile = stats?.calorieProfile;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.background,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Personal details',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                _DetailLine(label: 'Name', value: _user?.name ?? '—'),
                _DetailLine(label: 'Email', value: _user?.email ?? '—'),
                _DetailLine(
                  label: 'Gender',
                  value: profile == null
                      ? 'Not available'
                      : _formatGender(profile.sex),
                ),
                _DetailLine(
                  label: 'Birth date',
                  value: profile == null
                      ? 'Not available'
                      : _formatBirthDate(profile.birthDate),
                ),
                if (profile != null) ...[
                  _DetailLine(
                    label: 'Height',
                    value: _formatMeasurement(profile.heightCm, 'cm'),
                  ),
                  _DetailLine(
                    label: 'Weight',
                    value: _formatMeasurement(profile.weightKg, 'kg'),
                  ),
                  _DetailLine(
                    label: 'Daily calorie target',
                    value: profile.goalKcal == null
                        ? 'Not set'
                        : '${profile.goalKcal} kcal',
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _openCalorieSettings();
                    },
                    child: const Text('Edit nutrition details'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatMeasurement(double? value, String unit) => value == null
      ? 'Not set'
      : '${value % 1 == 0 ? value.toInt() : value} $unit';

  String _formatBirthDate(String value) {
    if (value.isEmpty) return 'Not set';
    final date = DateTime.tryParse(value);
    if (date == null) return value;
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _formatGender(String value) => switch (value) {
    'male' => 'Male',
    'female' => 'Female',
    _ => 'Not set',
  };

  Future<void> _logout() async {
    setState(() => _isLoggingOut = true);
    try {
      await context.read<AuthState>().logout();
    } catch (_) {
      // AuthState clears the local session even if the server call fails.
    }
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const AuthPage()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final appTheme = context.watch<AppThemeController>();
    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: IconButton(
            tooltip: 'Back',
            onPressed: () {
              HapticFeedback.mediumImpact();
              Navigator.maybePop(context);
            },
            style: IconButton.styleFrom(
              backgroundColor: AppColors.surface,
              side: BorderSide(color: AppColors.border),
              shape: const CircleBorder(),
            ),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 17),
          ),
        ),
        title: const Text('Profile'),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FutureBuilder<_ProfileStats>(
                    future: _statsFuture,
                    builder: (context, snapshot) => _ProfileCard(
                      user: _user,
                      streak: snapshot.data?.activeStreak,
                      onEdit: _showPersonalDetails,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder<_ProfileStats>(
                    future: _statsFuture,
                    builder: (context, snapshot) => _StatsRow(
                      stats: snapshot.data,
                      isLoading:
                          snapshot.connectionState == ConnectionState.waiting,
                      onRetry: () =>
                          setState(() => _statsFuture = _loadStats()),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const _SectionLabel('ACCOUNT'),
                  const SizedBox(height: 8),
                  _SettingsGroup(
                    children: [
                      _SettingsRow(
                        icon: Icons.person_outline_rounded,
                        iconBackground: AppColors.surfaceSubtle,
                        title: 'Personal details',
                        onTap: _showPersonalDetails,
                      ),
                      _SettingsRow(
                        icon: Icons.adjust_rounded,
                        iconBackground: AppColors.primarySoft,
                        iconColor: AppColors.primaryDark,
                        title: 'Goals & daily target',
                        trailing: FutureBuilder<_ProfileStats>(
                          future: _statsFuture,
                          builder: (context, snapshot) {
                            final target =
                                snapshot.data?.calorieProfile.goalKcal;
                            return Text(
                              target == null ? 'Set goal' : '$target kcal',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            );
                          },
                        ),
                        onTap: _openCalorieTracker,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const _SectionLabel('PREFERENCES'),
                  const SizedBox(height: 8),
                  _SettingsGroup(
                    children: [
                      _DarkModeRow(
                        isEnabled: appTheme.isDarkMode,
                        onChanged: appTheme.setDarkMode,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const _SectionLabel('ABOUT CALOREAT'),
                  const SizedBox(height: 8),
                  _SettingsGroup(
                    children: [
                      _SettingsRow(
                        icon: Icons.star_outline_rounded,
                        iconBackground: AppColors.primarySoft,
                        iconColor: AppColors.primaryDark,
                        title: 'Reviews',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ReviewsPage(),
                            ),
                          );
                        },
                      ),
                      _SettingsRow(
                        icon: Icons.shield_outlined,
                        iconBackground: AppColors.successSoft,
                        iconColor: AppColors.successDark,
                        title: 'Terms & Privacy',
                        onTap: _showTermsNotice,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _LogoutButton(isLoading: _isLoggingOut, onPressed: _logout),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showTermsNotice() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Terms & Privacy'),
        content: const Text(
          'Terms and privacy information is not available in the app yet.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _ProfileStats {
  const _ProfileStats({
    required this.calorieProfile,
    required this.todayEntries,
    required this.week,
  });

  final CalorieProfile calorieProfile;
  final List<CalorieEntry> todayEntries;
  final List<CalorieDayTotal> week;

  int get activeStreak {
    if (week.isEmpty) return 0;
    var index = week.length - 1;
    if (week[index].kcal <= 0 && index > 0) index--;
    var count = 0;
    for (; index >= 0; index--) {
      if (week[index].kcal <= 0) break;
      count++;
    }
    return count;
  }

  int get mealsToday => todayEntries.map((entry) => entry.meal).toSet().length;

  int? get averageKcalPerLoggedDay {
    final loggedDays = week.where((day) => day.kcal > 0).toList();
    if (loggedDays.isEmpty) return null;
    final total = loggedDays.fold<double>(0, (sum, day) => sum + day.kcal);
    return (total / loggedDays.length).round();
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.user,
    required this.streak,
    required this.onEdit,
  });

  final User? user;
  final int? streak;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final name = user?.name.trim() ?? '';
    final email = user?.email.trim() ?? '';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0B1A170F),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          UserAvatar(user: user, radius: 36),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? 'Caloreat user' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (email.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
                if (streak != null && streak! > 0) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.local_fire_department_rounded,
                          size: 13,
                          color: AppColors.primaryDark,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${streak == 7 ? '7+' : streak}-day streak',
                          style: TextStyle(
                            color: AppColors.primaryDark,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 15),
            label: const Text('Edit'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textPrimary,
              backgroundColor: AppColors.surfaceSubtle,
              side: BorderSide(color: AppColors.border),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({
    required this.stats,
    required this.isLoading,
    required this.onRetry,
  });

  final _ProfileStats? stats;
  final bool isLoading;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final values = [
      (stats?.calorieProfile.goalKcal?.toString() ?? '—', 'Daily kcal'),
      (stats?.mealsToday.toString() ?? (isLoading ? '…' : '—'), 'Meals today'),
      (stats?.averageKcalPerLoggedDay?.toString() ?? '—', 'Avg / day'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var index = 0; index < values.length; index++) ...[
              if (index > 0) const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(13, 12, 8, 11),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x081A170F),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        values[index].$1,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        values[index].$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        if (stats == null && !isLoading)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Retry stats'),
            ),
          ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: TextStyle(
      color: AppColors.textSecondary,
      fontSize: 12,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.7,
    ),
  );
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppColors.border),
      boxShadow: const [
        BoxShadow(
          color: Color(0x081A170F),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(21),
      child: Column(
        children: [
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0) Divider(height: 1, color: AppColors.border),
            children[index],
          ],
        ],
      ),
    ),
  );
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.iconBackground,
    required this.title,
    required this.onTap,
    this.iconColor,
    this.trailing,
  });

  final IconData icon;
  final Color iconBackground;
  final Color? iconColor;
  final String title;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: () {
        HapticFeedback.mediumImpact();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                color: iconColor ?? AppColors.textPrimary,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (trailing != null) ...[trailing!, const SizedBox(width: 6)],
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF9B9589)),
          ],
        ),
      ),
    ),
  );
}

class _DarkModeRow extends StatelessWidget {
  const _DarkModeRow({required this.isEnabled, required this.onChanged});

  final bool isEnabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.dark_mode_outlined, color: Color(0xFF3478E5)),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Text(
            'Dark mode',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
        Switch(
          value: isEnabled,
          onChanged: onChanged,
          thumbColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? const Color(0xFF161511)
                : Colors.white;
          }),
          trackColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.primary;
            }
            return AppColors.darkMode
                ? const Color(0xFF444038)
                : const Color(0xFFE8E2D6);
          }),
          trackOutlineColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? Colors.transparent
                : AppColors.border;
          }),
        ),
      ],
    ),
  );
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: TextStyle(color: AppColors.textSecondary)),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _LogoutButton extends StatelessWidget {
  const _LogoutButton({required this.isLoading, required this.onPressed});

  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tint = AppColors.danger.withValues(alpha: 0.06);
    return OutlinedButton.icon(
      onPressed: isLoading ? null : onPressed,
      icon: isLoading
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.danger,
              ),
            )
          : const Icon(Icons.logout_rounded, size: 19),
      label: const Text('Log out'),
      style: OutlinedButton.styleFrom(
        backgroundColor: tint,
        foregroundColor: AppColors.danger,
        side: BorderSide(color: AppColors.border),
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    );
  }
}
