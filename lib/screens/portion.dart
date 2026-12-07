import 'package:caloreat_mobile/models/portion_guide.dart';
import 'package:caloreat_mobile/config.dart';
import 'package:caloreat_mobile/services/api_client.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:caloreat_mobile/widgets/app_bar.dart';
import 'package:caloreat_mobile/widgets/bottom_navbar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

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
    final auth = context.watch<AuthState>();
    final authToken = widget.authToken ?? auth.token;
    final canManageGuides =
        (widget.canManageGuides || auth.user?.isAdmin == true) &&
        authToken != null;

    return Scaffold(
      appBar: const AppBars(),
      body: FutureBuilder<PortionGuideResponse>(
        future: _guidesFuture,
        builder: (context, snapshot) {
          final response = snapshot.data;
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                sliver: SliverToBoxAdapter(child: _buildHeader(response)),
              ),
              SliverToBoxAdapter(child: _buildMealFilters()),
              if (snapshot.connectionState == ConnectionState.waiting &&
                  response == null)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(color: Color(0xFFEFB60A)),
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
                  sliver: SliverList.separated(
                    itemCount: response.guides.length,
                    itemBuilder: (context, index) => _GuideCard(
                      guide: response.guides[index],
                      canManage: canManageGuides,
                      onEdit: () => _editGuide(response.guides[index]),
                      onDelete: () => _deleteGuide(response.guides[index]),
                    ),
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                  ),
                ),
            ],
          );
        },
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 3),
      floatingActionButton: canManageGuides
          ? FloatingActionButton.extended(
              onPressed: _createGuide,
              backgroundColor: const Color(0xFFEFB60A),
              foregroundColor: const Color(0xFF2A2108),
              icon: const Icon(Icons.add),
              label: const Text('Add guide'),
            )
          : null,
    );
  }

  Widget _buildHeader(PortionGuideResponse? response) {
    final dailyGoal = response?.dailyCalorieGoal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'PORTION GUIDE',
          style: TextStyle(
            color: Color(0xFF9A7412),
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Build a balanced plate',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: const Color(0xFF2A2108),
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Simple portion ideas for meals throughout your day.',
          style: TextStyle(color: Color(0xFF756B54), height: 1.4),
        ),
        if (response?.hasCompleteProfile == true && dailyGoal != null) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1C2),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.local_fire_department,
                  color: Color(0xFF9A7412),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Your daily target is $dailyGoal kcal. Portions below are adjusted to your profile.',
                    style: const TextStyle(
                      color: Color(0xFF54420E),
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMealFilters() {
    return SizedBox(
      height: 58,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        scrollDirection: Axis.horizontal,
        itemCount: _mealFilters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (label, mealType) = _mealFilters[index];
          final selected = _selectedMeal == mealType;
          return ChoiceChip(
            label: Text(label),
            selected: selected,
            onSelected: (_) => _selectMeal(mealType),
            selectedColor: const Color(0xFFEFB60A),
            backgroundColor: Colors.white,
            labelStyle: TextStyle(
              color: selected
                  ? const Color(0xFF2A2108)
                  : const Color(0xFF625A49),
              fontWeight: FontWeight.w700,
            ),
            side: BorderSide(
              color: selected
                  ? const Color(0xFFEFB60A)
                  : const Color(0xFFE8E1D1),
            ),
            shape: const StadiumBorder(),
          );
        },
      ),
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
            const Text(
              'Check your connection and try again.',
              style: TextStyle(color: Color(0xFF756B54)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _retry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFEFB60A),
                foregroundColor: const Color(0xFF2A2108),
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
            const Text(
              'Try another meal filter later.',
              style: TextStyle(color: Color(0xFF756B54)),
              textAlign: TextAlign.center,
            ),
          ],
        ),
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
  });

  final PortionGuide guide;
  final bool canManage;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final imageUri = Uri.tryParse(guide.imageUrl);
    final apiUri = Uri.tryParse(apiBaseUrl);
    final hasImage =
        imageUri != null &&
        apiUri != null &&
        imageUri.hasScheme &&
        (imageUri.scheme == 'https' || imageUri.scheme == 'http') &&
        imageUri.host == apiUri.host &&
        imageUri.port == apiUri.port &&
        imageUri.userInfo.isEmpty;

    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Color(0xFFECE5D6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasImage)
            Image.network(
              guide.imageUrl,
              height: 164,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const _ImagePlaceholder(),
            )
          else
            const _ImagePlaceholder(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _MealBadge(mealType: guide.mealType),
                    const Spacer(),
                    if (canManage)
                      PopupMenuButton<String>(
                        tooltip: 'Manage guide',
                        onSelected: (action) {
                          if (action == 'edit') onEdit();
                          if (action == 'delete') onDelete();
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Edit')),
                          PopupMenuItem(value: 'delete', child: Text('Delete')),
                        ],
                      ),
                    if (guide.referenceKcal > 0)
                      Text(
                        '${guide.referenceKcal} kcal',
                        style: const TextStyle(
                          color: Color(0xFF8B6810),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  guide.title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: const Color(0xFF2A2108),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (guide.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    guide.description,
                    style: const TextStyle(
                      color: Color(0xFF756B54),
                      height: 1.4,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                const Text(
                  'THE BALANCED PLATE',
                  style: TextStyle(
                    color: Color(0xFF9A7412),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _ServingItem(
                        label: 'Vegetables',
                        description: guide.vegetables,
                        grams: guide.vegetablesGrams,
                        personalizedGrams:
                            guide.personalizedPortions?['vegetables_grams'],
                        icon: Icons.spa_outlined,
                        color: const Color(0xFF4D7B3B),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ServingItem(
                        label: 'Protein',
                        description: guide.protein,
                        grams: guide.proteinGrams,
                        personalizedGrams:
                            guide.personalizedPortions?['protein_grams'],
                        icon: Icons.restaurant_outlined,
                        color: const Color(0xFFB26732),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ServingItem(
                        label: 'Carbs',
                        description: guide.carbohydrates,
                        grams: guide.carbohydratesGrams,
                        personalizedGrams:
                            guide.personalizedPortions?['carbohydrates_grams'],
                        icon: Icons.grain,
                        color: const Color(0xFF9A7412),
                      ),
                    ),
                  ],
                ),
                if (guide.personalizedPortions != null) ...[
                  const SizedBox(height: 13),
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        size: 16,
                        color: Color(0xFF9A7412),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Personalized for ${guide.personalizedPortions!['target_kcal']} kcal',
                        style: const TextStyle(
                          color: Color(0xFF756B54),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ServingItem extends StatelessWidget {
  const _ServingItem({
    required this.label,
    required this.description,
    required this.grams,
    required this.personalizedGrams,
    required this.icon,
    required this.color,
  });

  final String label;
  final String description;
  final int grams;
  final int? personalizedGrams;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final displayGrams = personalizedGrams ?? grams;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 11, 10, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFAE9),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(height: 7),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF2A2108),
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            displayGrams > 0 ? '${displayGrams}g' : description,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (displayGrams > 0 && description.trim().isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF756B54),
                fontSize: 10,
                height: 1.25,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MealBadge extends StatelessWidget {
  const _MealBadge({required this.mealType});

  final String mealType;

  @override
  Widget build(BuildContext context) {
    final label = mealType.isEmpty
        ? 'Meal'
        : '${mealType[0].toUpperCase()}${mealType.substring(1)}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1C2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF76570B),
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 164,
      width: double.infinity,
      color: const Color(0xFFFFF1C2),
      alignment: Alignment.center,
      child: const Icon(
        Icons.restaurant_menu,
        size: 42,
        color: Color(0xFFB5943B),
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
    final isEditing = widget.guide != null;
    return AlertDialog(
      title: Text(isEditing ? 'Edit portion guide' : 'Add portion guide'),
      content: SizedBox(
        width: 460,
        height: 540,
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _titleController,
                maxLength: 120,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (value) => _required(value, 'Title'),
              ),
              DropdownButtonFormField<String>(
                initialValue: _mealType,
                decoration: const InputDecoration(labelText: 'Meal'),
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
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
                minLines: 2,
                maxLines: 4,
                validator: (value) => _required(value, 'Description'),
              ),
              const SizedBox(height: 12),
              const Text(
                'Vegetables',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              TextFormField(
                controller: _vegetablesController,
                decoration: const InputDecoration(
                  labelText: 'Portion description',
                  hintText: 'e.g. Half the plate',
                ),
                validator: (value) => _required(value, 'Vegetable portion'),
              ),
              _gramsField(_vegetablesGramsController, 'Vegetable grams'),
              const SizedBox(height: 12),
              const Text(
                'Protein',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              TextFormField(
                controller: _proteinController,
                decoration: const InputDecoration(
                  labelText: 'Portion description',
                  hintText: 'e.g. A quarter of the plate',
                ),
                validator: (value) => _required(value, 'Protein portion'),
              ),
              _gramsField(_proteinGramsController, 'Protein grams'),
              const SizedBox(height: 12),
              const Text(
                'Carbohydrates',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              TextFormField(
                controller: _carbohydratesController,
                decoration: const InputDecoration(
                  labelText: 'Portion description',
                  hintText: 'e.g. A quarter of the plate',
                ),
                validator: (value) => _required(value, 'Carbohydrate portion'),
              ),
              _gramsField(_carbohydratesGramsController, 'Carbohydrate grams'),
              _gramsField(
                _referenceKcalController,
                'Reference calories (kcal)',
                suffix: 'kcal',
              ),
              TextFormField(
                controller: _imageUrlController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Image URL (optional)',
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
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFEFB60A),
            foregroundColor: const Color(0xFF2A2108),
          ),
          child: Text(isEditing ? 'Save changes' : 'Create guide'),
        ),
      ],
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
      decoration: InputDecoration(labelText: label, suffixText: suffix),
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
    final apiUri = Uri.tryParse(apiBaseUrl);
    if (uri == null ||
        apiUri == null ||
        !uri.hasScheme ||
        uri.host.isEmpty ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host != apiUri.host ||
        uri.port != apiUri.port ||
        uri.userInfo.isNotEmpty) {
      final allowedHost = apiUri?.hasAuthority == true
          ? '${apiUri!.host}:${apiUri.port}'
          : 'the API server';
      return 'Use an HTTP or HTTPS image URL from $allowedHost';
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
