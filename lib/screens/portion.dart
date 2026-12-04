import 'package:caloreat_mobile/models/portion_guide.dart';
import 'package:caloreat_mobile/services/api_client.dart';
import 'package:caloreat_mobile/widgets/app_bar.dart';
import 'package:caloreat_mobile/widgets/bottom_navbar.dart';
import 'package:material_ui/material_ui.dart';

class PortionPage extends StatefulWidget {
  const PortionPage({super.key});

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

  @override
  void initState() {
    super.initState();
    _guidesFuture = _apiClient.getPortionGuides();
  }

  void _selectMeal(String? mealType) {
    if (_selectedMeal == mealType) return;
    setState(() {
      _selectedMeal = mealType;
      _guidesFuture = _apiClient.getPortionGuides(mealType: mealType);
    });
  }

  void _retry() {
    setState(() {
      _guidesFuture = _apiClient.getPortionGuides(mealType: _selectedMeal);
    });
  }

  @override
  Widget build(BuildContext context) {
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
                    itemBuilder: (context, index) =>
                        _GuideCard(guide: response.guides[index]),
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                  ),
                ),
            ],
          );
        },
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 3),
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
  const _GuideCard({required this.guide});

  final PortionGuide guide;

  @override
  Widget build(BuildContext context) {
    final imageUri = Uri.tryParse(guide.imageUrl);
    final hasImage =
        imageUri != null &&
        imageUri.hasScheme &&
        (imageUri.scheme == 'https' || imageUri.scheme == 'http');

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
