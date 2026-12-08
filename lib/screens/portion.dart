import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/models/portion_guide.dart';
import 'package:caloreat_mobile/config.dart';
import 'package:caloreat_mobile/screens/auth.dart';
import 'package:caloreat_mobile/screens/calorie.dart';
import 'package:caloreat_mobile/services/api_client.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:caloreat_mobile/widgets/app_bar.dart';
import 'package:caloreat_mobile/widgets/bottom_navbar.dart';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Uri? _resolveGuideImageUri(String value) {
  final parsed = Uri.tryParse(value.trim());
  if (parsed == null || parsed.userInfo.isNotEmpty) return null;

  final baseUri = Uri.tryParse(apiBaseUrl);
  final uri = parsed.hasScheme ? parsed : baseUri?.resolveUri(parsed);
  if (uri == null ||
      !uri.hasScheme ||
      uri.host.isEmpty ||
      (uri.scheme != 'http' && uri.scheme != 'https') ||
      uri.userInfo.isNotEmpty) {
    return null;
  }
  return uri;
}

class PortionPage extends StatefulWidget {
  const PortionPage({super.key, this.authToken, this.canManageGuides = false});

  final String? authToken;
  final bool canManageGuides;

  @override
  State<PortionPage> createState() => _PortionPageState();
}

class _PortionPageState extends State<PortionPage> {
  static const _mealFilters = <(String, String?)>[
    ('All', null),
    ('Breakfast', 'breakfast'),
    ('Lunch', 'lunch'),
    ('Dinner', 'dinner'),
    ('Snack', 'snack'),
  ];

  final _apiClient = ApiClient();
  String? _selectedMeal;
  late Future<PortionGuideResponse> _guidesFuture;

  String? get _authToken => widget.authToken ?? context.read<AuthState>().token;

  @override
  void initState() {
    super.initState();
    _guidesFuture = _apiClient.getPortionGuides(token: _authToken);
  }

  void _selectMeal(String? mealType) {
    if (_selectedMeal == mealType) return;
    setState(() {
      _selectedMeal = mealType;
      _guidesFuture = _apiClient.getPortionGuides(
        mealType: mealType,
        token: _authToken,
      );
    });
  }

  void _retry() {
    setState(() {
      _guidesFuture = _apiClient.getPortionGuides(
        mealType: _selectedMeal,
        token: _authToken,
      );
    });
  }

  Future<void> _createGuide() async {
    final guideData = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _PortionGuideFormDialog(),
    );
    if (guideData == null || !mounted) return;

    try {
      await _apiClient.createPortionGuide(guideData, token: _authToken!);
      if (!mounted) return;
      _refreshGuides();
      _showMessage('Portion guide created.');
    } catch (_) {
      if (!mounted) return;
      final refreshed = await _refreshGuidesAndWait();
      if (!mounted) return;
      _showMessage(
        refreshed
            ? 'Could not confirm whether the guide was created. Check the refreshed list before retrying.'
            : 'Could not confirm whether the guide was created. Refresh the list before retrying.',
      );
    }
  }

  Future<void> _editGuide(PortionGuide guide) async {
    final guideData = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _PortionGuideFormDialog(guide: guide),
    );
    if (guideData == null || !mounted) return;

    try {
      await _apiClient.updatePortionGuide(
        guide.id,
        guideData,
        token: _authToken!,
      );
      if (!mounted) return;
      _refreshGuides();
      _showMessage('Portion guide updated.');
    } catch (_) {
      if (!mounted) return;
      final refreshed = await _refreshGuidesAndWait();
      if (!mounted) return;
      _showMessage(
        refreshed
            ? 'Could not confirm whether the guide was updated. Check the refreshed list before retrying.'
            : 'Could not confirm whether the guide was updated. Refresh the list before retrying.',
      );
    }
  }

  Future<void> _deleteGuide(PortionGuide guide) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete portion guide?'),
        content: Text('“${guide.title}” will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB3261E),
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _apiClient.deletePortionGuide(guide.id, token: _authToken!);
      if (!mounted) return;
      _refreshGuides();
      _showMessage('Portion guide deleted.');
    } catch (_) {
      if (!mounted) return;
      final refreshed = await _refreshGuidesAndWait();
      if (!mounted) return;
      _showMessage(
        refreshed
            ? 'Could not confirm whether the guide was deleted. Check the refreshed list before retrying.'
            : 'Could not confirm whether the guide was deleted. Refresh the list before retrying.',
      );
    }
  }

  void _refreshGuides() {
    setState(() {
      _guidesFuture = _apiClient.getPortionGuides(
        mealType: _selectedMeal,
        token: _authToken,
      );
    });
  }

  Future<bool> _refreshGuidesAndWait() async {
    final future = _apiClient.getPortionGuides(
      mealType: _selectedMeal,
      token: _authToken,
    );
    setState(() => _guidesFuture = future);
    try {
      await future;
      return true;
    } catch (_) {
      return false;
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppThemeController>();
    final auth = context.watch<AuthState>();
    final authToken = widget.authToken ?? auth.token;
    final canManageGuides =
        (widget.canManageGuides || auth.user?.isAdmin == true) &&
        authToken != null;

    return Scaffold(
      appBar: AppBars(),
      body: FutureBuilder<PortionGuideResponse>(
        future: _guidesFuture,
        builder: (context, snapshot) {
          final response = snapshot.data;
          return RefreshIndicator(
            onRefresh: () async {
              await _refreshGuidesAndWait();
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  sliver: SliverToBoxAdapter(child: _buildHeader(response)),
                ),
                SliverToBoxAdapter(child: _buildMealFilters()),
                if ((response?.guides.isNotEmpty ?? false) || canManageGuides)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    sliver: SliverToBoxAdapter(
                      child: _buildGuideSectionHeader(canManageGuides),
                    ),
                  ),
                if (snapshot.connectionState == ConnectionState.waiting &&
                    response == null)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFEFB60A),
                      ),
                    ),
                  )
                else if (snapshot.hasError && response == null)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _buildErrorState(),
                  )
                else if (response == null || response.guides.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _buildEmptyState(),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                    sliver: SliverToBoxAdapter(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          const cardGap = 16.0;
                          const minCardWidth = 380.0;
                          final columns =
                              ((constraints.maxWidth + cardGap) /
                                      (minCardWidth + cardGap))
                                  .floor()
                                  .clamp(1, math.min(4, response.guides.length))
                                  .toInt();
                          final cardWidth =
                              (constraints.maxWidth - cardGap * (columns - 1)) /
                              columns;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (
                                var rowStart = 0;
                                rowStart < response.guides.length;
                                rowStart += columns
                              ) ...[
                                if (rowStart > 0) const SizedBox(height: 16),
                                Builder(
                                  builder: (context) {
                                    final rowEnd = math
                                        .min(
                                          rowStart + columns,
                                          response.guides.length,
                                        )
                                        .toInt();
                                    return Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        for (
                                          var index = rowStart;
                                          index < rowEnd;
                                          index++
                                        ) ...[
                                          SizedBox(
                                            width: cardWidth,
                                            child: _GuideCard(
                                              guide: response.guides[index],
                                              canManage: canManageGuides,
                                              onEdit: () => _editGuide(
                                                response.guides[index],
                                              ),
                                              onDelete: () => _deleteGuide(
                                                response.guides[index],
                                              ),
                                              onPersonalize:
                                                  _openPersonalization,
                                            ),
                                          ),
                                          if (index + 1 < rowEnd)
                                            const SizedBox(width: cardGap),
                                        ],
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: BottomNavBar(currentIndex: 3),
    );
  }

  Widget _buildHeader(PortionGuideResponse? response) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Portion Guide',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          'Explore balanced meal ideas with portions tailored to your goals.',
          style: TextStyle(color: AppColors.textSecondary, height: 1.4),
        ),
        const SizedBox(height: 14),
        _DailyTargetCard(response: response),
      ],
    );
  }

  Widget _buildGuideSectionHeader(bool canManageGuides) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Featured guide',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (canManageGuides)
          OutlinedButton.icon(
            onPressed: _createGuide,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add guide'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryDark,
              side: const BorderSide(color: Color(0xFFD8CFBE)),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            ),
          ),
      ],
    );
  }

  void _openPersonalization() {
    if (_authToken == null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AuthPage()),
      );
      return;
    }
    BottomNavBar.navigateToTab(context, const CaloriePage());
  }

  Widget _buildMealFilters() {
    return SizedBox(
      height: 58,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var index = 0; index < _mealFilters.length; index++) ...[
                    if (index > 0) const SizedBox(width: 8),
                    _buildMealFilterChip(_mealFilters[index]),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMealFilterChip((String, String?) filter) {
    final (label, mealType) = filter;
    final selected = _selectedMeal == mealType;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => _selectMeal(mealType),
      selectedColor: const Color(0xFFEFB60A),
      checkmarkColor: const Color(0xFF161511),
      backgroundColor: AppColors.surface,
      labelStyle: TextStyle(
        color: selected ? const Color(0xFF161511) : AppColors.textPrimary,
        fontWeight: FontWeight.w700,
      ),
      side: BorderSide(
        color: selected ? const Color(0xFFEFB60A) : AppColors.border,
      ),
      shape: const StadiumBorder(),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 42,
              color: Color(0xFF9B917B),
            ),
            const SizedBox(height: 12),
            const Text(
              'Could not load portion guides',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Check your connection and try again.',
              style: TextStyle(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _retry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFEFB60A),
                foregroundColor: AppColors.primaryDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.restaurant_menu,
              size: 42,
              color: Color(0xFF9B917B),
            ),
            const SizedBox(height: 12),
            Text(
              _selectedMeal == null
                  ? 'No portion guides yet'
                  : 'No ${_selectedMeal!} guides yet',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Try another meal filter later.',
              style: TextStyle(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyTargetCard extends StatelessWidget {
  const _DailyTargetCard({required this.response});

  final PortionGuideResponse? response;

  static const _mealBreakdown = <(String, String, int, Color)>[
    ('Breakfast', 'breakfast', 25, Color(0xFFF3B600)),
    ('Lunch', 'lunch', 35, Color(0xFFE75A3C)),
    ('Dinner', 'dinner', 30, Color(0xFF159B62)),
    ('Snack', 'snack', 10, Color(0xFF4386F5)),
  ];

  @override
  Widget build(BuildContext context) {
    final hasProfile = response?.hasCompleteProfile == true;
    final goal = response?.dailyCalorieGoal ?? 2000;
    final targets = response?.mealTargets ?? const <String, int>{};
    final mealValues = _mealBreakdown
        .map((meal) {
          final (label, key, percent, color) = meal;
          return (
            label,
            percent,
            targets[key] ?? (goal * percent / 100).round(),
            color,
          );
        })
        .toList(growable: false);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A241C0A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Your daily target',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: const BorderRadius.all(Radius.circular(20)),
                ),
                child: Text(
                  hasProfile ? 'Personalised' : 'Estimated',
                  style: TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                goal.toStringAsFixed(0),
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 27,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'kcal / day',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Row(
              children: [
                for (final meal in _mealBreakdown)
                  Expanded(
                    flex: meal.$3,
                    child: Container(height: 9, color: meal.$4),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < mealValues.length; i += 2) ...[
            Row(
              children: [
                Expanded(child: _MealTargetTile(meal: mealValues[i])),
                const SizedBox(width: 8),
                Expanded(child: _MealTargetTile(meal: mealValues[i + 1])),
              ],
            ),
            if (i == 0) const SizedBox(height: 7),
          ],
          const SizedBox(height: 10),
          Text(
            'Meal splits are suggestions, not strict limits.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _MealTargetTile extends StatelessWidget {
  const _MealTargetTile({required this.meal});

  final (String, int, int, Color) meal;

  @override
  Widget build(BuildContext context) {
    final (label, percent, kcal, color) = meal;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '$kcal kcal · $percent%',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.guide,
    required this.canManage,
    required this.onEdit,
    required this.onDelete,
    required this.onPersonalize,
  });

  final PortionGuide guide;
  final bool canManage;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onPersonalize;

  @override
  Widget build(BuildContext context) {
    final imageUri = _resolveGuideImageUri(guide.imageUrl);
    final vegetablesGrams =
        guide.personalizedPortions?['vegetables_grams'] ??
        guide.vegetablesGrams;
    final proteinGrams =
        guide.personalizedPortions?['protein_grams'] ?? guide.proteinGrams;
    final carbohydratesGrams =
        guide.personalizedPortions?['carbohydrates_grams'] ??
        guide.carbohydratesGrams;

    return Card(
      margin: EdgeInsets.zero,
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: 2.05,
                child: SizedBox(
                  width: double.infinity,
                  child: imageUri != null
                      ? Image.network(
                          imageUri.toString(),
                          fit: BoxFit.cover,
                          webHtmlElementStrategy:
                              WebHtmlElementStrategy.fallback,
                          errorBuilder: (_, _, _) => const _ImagePlaceholder(),
                        )
                      : const _ImagePlaceholder(),
                ),
              ),
              Positioned(
                left: 13,
                top: 13,
                child: Row(
                  children: [
                    _ImageBadge(label: _mealLabel(guide.mealType)),
                    if (guide.referenceKcal > 0) ...[
                      const SizedBox(width: 7),
                      _ImageBadge(
                        label: '~${guide.referenceKcal} kcal',
                        dark: true,
                      ),
                    ],
                  ],
                ),
              ),
              if (canManage)
                Positioned(
                  top: 9,
                  right: 9,
                  child: Material(
                    color: AppColors.surface,
                    shape: const CircleBorder(),
                    child: PopupMenuButton<String>(
                      tooltip: 'Manage guide',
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
                      onSelected: (action) {
                        if (action == 'edit') onEdit();
                        if (action == 'delete') onDelete();
                      },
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
                                color: Color(0xFFDC2626),
                              ),
                              SizedBox(width: 12),
                              Text(
                                'Delete',
                                style: TextStyle(
                                  color: Color(0xFFDC2626),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  guide.title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (guide.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    guide.description,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                _IsiPiringkuCard(
                  vegetablesGrams: vegetablesGrams,
                  proteinGrams: proteinGrams,
                  carbohydratesGrams: carbohydratesGrams,
                ),
                const SizedBox(height: 16),
                Text(
                  'SUGGESTED AMOUNTS',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 10),
                _PortionRecommendation(
                  label: 'Vegetables',
                  description: guide.vegetables,
                  grams: vegetablesGrams,
                  icon: Icons.eco_outlined,
                  color: const Color(0xFF159B62),
                  background: const Color(0xFFE8F7F0),
                ),
                const SizedBox(height: 8),
                _PortionRecommendation(
                  label: 'Protein',
                  description: guide.protein,
                  grams: proteinGrams,
                  icon: Icons.restaurant_outlined,
                  color: const Color(0xFFE6533A),
                  background: const Color(0xFFFFEFEB),
                ),
                const SizedBox(height: 8),
                _PortionRecommendation(
                  label: 'Carbs',
                  description: guide.carbohydrates,
                  grams: carbohydratesGrams,
                  icon: Icons.grain,
                  color: const Color(0xFFC28F00),
                  background: const Color(0xFFFFF3C4),
                ),
                const SizedBox(height: 12),
                _PersonalizeCard(
                  personalizedPortions: guide.personalizedPortions,
                  onPressed: onPersonalize,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PortionRecommendation extends StatelessWidget {
  const _PortionRecommendation({
    required this.label,
    required this.description,
    required this.grams,
    required this.icon,
    required this.color,
    required this.background,
  });

  final String label;
  final String description;
  final int grams;
  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.darkMode ? AppColors.surfaceSubtle : background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (description.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              grams > 0 ? '~${grams}g' : '—',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _mealLabel(String mealType) => mealType.isEmpty
    ? 'Meal'
    : '${mealType[0].toUpperCase()}${mealType.substring(1)}';

class _ImageBadge extends StatelessWidget {
  const _ImageBadge({required this.label, this.dark = false});

  final String label;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: dark ? const Color(0xE6211F1A) : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: dark ? Colors.white : AppColors.textPrimary,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _IsiPiringkuCard extends StatelessWidget {
  const _IsiPiringkuCard({
    required this.vegetablesGrams,
    required this.proteinGrams,
    required this.carbohydratesGrams,
  });

  final int vegetablesGrams;
  final int proteinGrams;
  final int carbohydratesGrams;

  @override
  Widget build(BuildContext context) {
    final portions = [
      math.max(0, vegetablesGrams),
      math.max(0, proteinGrams),
      math.max(0, carbohydratesGrams),
    ];
    final plateSlices = _roundedPlateSlices(portions);
    final shares = plateSlices
        .map((count) => count / 12)
        .toList(growable: false);
    final fractions = plateSlices.map(_formatPlateFraction).toList();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            height: 64,
            child: CustomPaint(painter: _PlateDiagramPainter(shares)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Portion guide',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '${fractions[0]} of the plate for veggies, '
                  '${fractions[1]} for protein, and ${fractions[2]} for carbs '
                  'for sustained energy.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

List<int> _roundedPlateSlices(List<int> portions) {
  final total = portions.fold<int>(0, (sum, amount) => sum + amount);
  if (total <= 0) return const [6, 3, 3];

  const divisions = 12;
  final exact = portions.map((amount) => amount * divisions / total).toList();
  final slices = exact.map((value) => value.floor()).toList();
  var remainder = divisions - slices.fold<int>(0, (sum, count) => sum + count);
  final order = List<int>.generate(portions.length, (index) => index)
    ..sort((a, b) => (exact[b] - slices[b]).compareTo(exact[a] - slices[a]));
  for (var index = 0; index < remainder; index++) {
    slices[order[index % order.length]]++;
  }

  return slices;
}

String _formatPlateFraction(int count) {
  if (count == 0) return '0';
  const divisions = 12;
  final divisor = count.gcd(divisions);
  final numerator = count ~/ divisor;
  final denominator = divisions ~/ divisor;
  return numerator == denominator ? 'all' : '$numerator/$denominator';
}

class _PlateDiagramPainter extends CustomPainter {
  const _PlateDiagramPainter(this.shares);

  final List<double> shares;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 4;
    final circle = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(center, radius + 3, Paint()..color = AppColors.border);
    final colors = [
      const Color(0xFF159B62),
      const Color(0xFFE6533A),
      const Color(0xFFF0B400),
    ];
    var start = math.pi / 2;
    for (var index = 0; index < shares.length; index++) {
      final sweep = shares[index] * math.pi * 2;
      if (sweep <= 0) continue;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..arcTo(circle, start, sweep, false)
        ..close();
      canvas.drawPath(path, Paint()..color = colors[index]);
      start += sweep;
    }

    final divider = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.butt;
    start = math.pi / 2;
    for (final share in shares) {
      if (share > 0) {
        canvas.drawLine(
          center,
          Offset(
            center.dx + radius * math.cos(start),
            center.dy + radius * math.sin(start),
          ),
          divider,
        );
      }
      start += share * math.pi * 2;
    }
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _PlateDiagramPainter oldDelegate) =>
      oldDelegate.shares.length != shares.length ||
      List<int>.generate(
        shares.length,
        (index) => index,
      ).any((index) => oldDelegate.shares[index] != shares[index]);
}

class _PersonalizeCard extends StatelessWidget {
  const _PersonalizeCard({
    required this.personalizedPortions,
    required this.onPressed,
  });

  final Map<String, int>? personalizedPortions;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final personalized = personalizedPortions != null;
    final target = personalizedPortions?['target_kcal'];
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 10, 13),
      decoration: BoxDecoration(
        color: AppColors.darkMode
            ? AppColors.surfaceSubtle
            : AppColors.textPrimary,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  personalized
                      ? 'Tailored to your body'
                      : 'Tailor to your body',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  personalized
                      ? 'Portions scaled to your ${target ?? ''} kcal goal.'
                      : 'Add age, activity & goal for exact portions.',
                  style: const TextStyle(
                    color: Color(0xFFD3D0C8),
                    fontSize: 9,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFF3B600),
              foregroundColor: const Color(0xFF161511),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              minimumSize: Size.zero,
            ),
            child: Text(personalized ? 'View goal' : 'Personalise'),
          ),
        ],
      ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    context.watch<AppThemeController>();
    return Container(
      height: 164,
      width: double.infinity,
      color: AppColors.primarySoft,
      alignment: Alignment.center,
      child: Icon(
        Icons.restaurant_menu,
        size: 42,
        color: AppColors.primaryDark,
      ),
    );
  }
}

class _PortionGuideFormDialog extends StatefulWidget {
  const _PortionGuideFormDialog({this.guide});

  final PortionGuide? guide;

  @override
  State<_PortionGuideFormDialog> createState() =>
      _PortionGuideFormDialogState();
}

class _PortionGuideFormDialogState extends State<_PortionGuideFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _vegetablesController;
  late final TextEditingController _vegetablesGramsController;
  late final TextEditingController _proteinController;
  late final TextEditingController _proteinGramsController;
  late final TextEditingController _carbohydratesController;
  late final TextEditingController _carbohydratesGramsController;
  late final TextEditingController _referenceKcalController;
  late final TextEditingController _imageUrlController;
  late String _mealType;

  @override
  void initState() {
    super.initState();
    final guide = widget.guide;
    _titleController = TextEditingController(text: guide?.title ?? '');
    _descriptionController = TextEditingController(
      text: guide?.description ?? '',
    );
    _vegetablesController = TextEditingController(
      text: guide?.vegetables ?? '',
    );
    _vegetablesGramsController = TextEditingController(
      text: guide == null ? '' : '${guide.vegetablesGrams}',
    );
    _proteinController = TextEditingController(text: guide?.protein ?? '');
    _proteinGramsController = TextEditingController(
      text: guide == null ? '' : '${guide.proteinGrams}',
    );
    _carbohydratesController = TextEditingController(
      text: guide?.carbohydrates ?? '',
    );
    _carbohydratesGramsController = TextEditingController(
      text: guide == null ? '' : '${guide.carbohydratesGrams}',
    );
    _referenceKcalController = TextEditingController(
      text: guide == null ? '' : '${guide.referenceKcal}',
    );
    _imageUrlController = TextEditingController(text: guide?.imageUrl ?? '');
    _mealType = guide?.mealType ?? 'breakfast';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _vegetablesController.dispose();
    _vegetablesGramsController.dispose();
    _proteinController.dispose();
    _proteinGramsController.dispose();
    _carbohydratesController.dispose();
    _carbohydratesGramsController.dispose();
    _referenceKcalController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppThemeController>();
    final isEditing = widget.guide != null;
    return AlertDialog(
      title: Text(isEditing ? 'Edit portion guide' : 'Add portion guide'),
      titleTextStyle: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 22,
        fontWeight: FontWeight.w800,
      ),
      backgroundColor: AppColors.darkMode
          ? AppColors.surface
          : const Color(0xFFFBF8F1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
      content: SizedBox(
        width: 520,
        height: math.min(440, MediaQuery.sizeOf(context).height * 0.58),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 4),
            children: [
              TextFormField(
                controller: _titleController,
                maxLength: 120,
                decoration: _fieldDecoration(label: 'Title').copyWith(
                  counterText: '',
                  suffix: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _titleController,
                    builder: (context, value, _) => Text(
                      '${value.text.length}/120',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                validator: (value) => _required(value, 'Title'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _mealType,
                decoration: _fieldDecoration(label: 'Meal'),
                items: const [
                  DropdownMenuItem(
                    value: 'breakfast',
                    child: Text('Breakfast'),
                  ),
                  DropdownMenuItem(value: 'lunch', child: Text('Lunch')),
                  DropdownMenuItem(value: 'dinner', child: Text('Dinner')),
                  DropdownMenuItem(value: 'snack', child: Text('Snack')),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _mealType = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                decoration: _fieldDecoration(
                  label: 'Description',
                  hint: 'A short note about this meal',
                ),
                minLines: 2,
                maxLines: 3,
                validator: (value) => _required(value, 'Description'),
              ),
              const SizedBox(height: 16),
              _portionInputSection(
                label: 'Vegetables',
                descriptionController: _vegetablesController,
                gramsController: _vegetablesGramsController,
                hint: 'e.g. Timun, tomat',
                validationLabel: 'Vegetable portion',
                accent: const Color(0xFF159B62),
              ),
              const SizedBox(height: 12),
              _portionInputSection(
                label: 'Protein',
                descriptionController: _proteinController,
                gramsController: _proteinGramsController,
                hint: 'e.g. Ayam, telur',
                validationLabel: 'Protein portion',
                accent: const Color(0xFFE6533A),
              ),
              const SizedBox(height: 12),
              _portionInputSection(
                label: 'Carbohydrates',
                descriptionController: _carbohydratesController,
                gramsController: _carbohydratesGramsController,
                hint: 'e.g. Nasi',
                validationLabel: 'Carbohydrate portion',
                accent: const Color(0xFFC28F00),
              ),
              const SizedBox(height: 14),
              _gramsField(
                _referenceKcalController,
                'Reference calories (kcal)',
                suffix: 'kcal',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _imageUrlController,
                keyboardType: TextInputType.url,
                decoration: _fieldDecoration(
                  label: 'Image URL (optional)',
                  hint: 'Paste a public image link',
                ),
                validator: _validOptionalUrl,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: AppColors.primaryDark),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFEFB60A),
            foregroundColor: const Color(0xFF161511),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          ),
          child: Text(isEditing ? 'Save changes' : 'Create guide'),
        ),
      ],
      actionsPadding: const EdgeInsets.fromLTRB(16, 4, 20, 16),
    );
  }

  Widget _portionInputSection({
    required String label,
    required TextEditingController descriptionController,
    required TextEditingController gramsController,
    required String hint,
    required String validationLabel,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: AppColors.darkMode ? 0.14 : 0.045),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accent.withValues(alpha: AppColors.darkMode ? 0.35 : 0.18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: descriptionController,
                  decoration: _fieldDecoration(hint: hint),
                  validator: (value) => _required(value, validationLabel),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 112,
                child: _gramsField(gramsController, 'Amount'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration({
    String? label,
    String? hint,
    String? suffix,
  }) {
    final borderColor = AppColors.darkMode
        ? AppColors.border
        : const Color(0xFFE4DDCF);
    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixText: suffix,
      labelStyle: TextStyle(color: AppColors.textSecondary),
      hintStyle: TextStyle(color: AppColors.textSecondary),
      suffixStyle: TextStyle(color: AppColors.textSecondary),
      filled: true,
      fillColor: AppColors.darkMode
          ? AppColors.surfaceSubtle
          : const Color(0xFFFAF8F3),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFEFB60A), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD94B42)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD94B42), width: 1.5),
      ),
    );
  }

  Widget _gramsField(
    TextEditingController controller,
    String label, {
    String suffix = 'g',
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: _fieldDecoration(label: label, suffix: suffix),
      validator: (value) {
        final grams = int.tryParse(value?.trim() ?? '');
        if (grams == null || grams < 1 || grams > 2000) {
          return 'Enter a value from 1 to 2000';
        }
        return null;
      },
    );
  }

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label is required';
    return null;
  }

  String? _validOptionalUrl(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final uri = Uri.tryParse(value.trim());
    if (_resolveGuideImageUri(value) == null || uri == null || !uri.hasScheme) {
      return 'Enter a valid HTTP or HTTPS image URL';
    }
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, <String, dynamic>{
      'title': _titleController.text.trim(),
      'meal_type': _mealType,
      'description': _descriptionController.text.trim(),
      'vegetables': _vegetablesController.text.trim(),
      'vegetables_grams': int.parse(_vegetablesGramsController.text.trim()),
      'protein': _proteinController.text.trim(),
      'protein_grams': int.parse(_proteinGramsController.text.trim()),
      'carbohydrates': _carbohydratesController.text.trim(),
      'carbohydrates_grams': int.parse(
        _carbohydratesGramsController.text.trim(),
      ),
      'reference_kcal': int.parse(_referenceKcalController.text.trim()),
      'image_url': _imageUrlController.text.trim(),
    });
  }
}
