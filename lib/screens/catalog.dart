import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/models/catalog_food.dart';
import 'package:caloreat_mobile/services/api_client.dart';
import 'package:caloreat_mobile/widgets/app_bar.dart';
import 'package:caloreat_mobile/widgets/bottom_navbar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key, this.initialQuery});

  final String? initialQuery;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final TextEditingController _searchController = TextEditingController();

  static const Map<String, String> _categoryQueries = {
    'All': 'nasi',
    'Rice': 'nasi',
    'Protein': 'ayam telur daging',
    'Veggies': 'sayur',
    'Snacks': 'snack',
  };

  String _selectedCategory = 'All';
  String _activeQuery = 'nasi';
  int _currentPage = 1;
  int _totalResults = 0;
  bool _hasNext = false;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _errorMessage;
  final List<CatalogFood> _foods = [];
  bool _initialized = false;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    final trimmed = widget.initialQuery?.trim() ?? '';
    if (trimmed.isNotEmpty) {
      _activeQuery = trimmed;
      _searchController.text = trimmed;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _fetchFoods(reset: true);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchFoods({required bool reset}) async {
    final apiClient = context.read<ApiClient>();

    if (reset) {
      setState(() {
        _isLoading = true;
        _isLoadingMore = false;
        _errorMessage = null;
        _currentPage = 1;
      });
    } else {
      setState(() {
        _isLoadingMore = true;
      });
    }

    final targetPage = reset ? 1 : _currentPage + 1;
    final requestId = reset ? ++_requestId : _requestId;

    try {
      final response = await apiClient.getCatalogFoods(
        query: _activeQuery,
        page: targetPage,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        if (reset) {
          _foods
            ..clear()
            ..addAll(response.results);
        } else {
          _foods.addAll(response.results);
        }
        _currentPage = response.page;
        _totalResults = response.total;
        _hasNext = response.hasNext;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _errorMessage = 'Gagal memuat katalog makanan. Periksa koneksi server.';
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  void _onSearchSubmitted(String value) {
    final trimmed = value.trim();
    setState(() {
      _selectedCategory = 'All';
      _activeQuery = trimmed.isEmpty ? 'nasi' : trimmed;
    });
    _fetchFoods(reset: true);
  }

  void _onCategorySelected(String category) {
    final mappedQuery = _categoryQueries[category] ?? 'nasi';
    setState(() {
      _selectedCategory = category;
      _activeQuery = mappedQuery;
      _searchController.text = category == 'All' ? '' : mappedQuery;
    });
    _fetchFoods(reset: true);
  }

  Color _nutriscoreColor(String grade) {
    switch (grade.toUpperCase()) {
      case 'A':
        return const Color(0xFF1E8E3E);
      case 'B':
        return const Color(0xFF7CB342);
      case 'C':
        return const Color(0xFFFBC02D);
      case 'D':
        return const Color(0xFFEF6C00);
      case 'E':
        return const Color(0xFFD32F2F);
      default:
        return Colors.grey.shade500;
    }
  }

  String _formatMacro(double? value) {
    if (value == null) return '-';
    return value % 1 == 0
        ? '${value.toInt()}g'
        : '${value.toStringAsFixed(1)}g';
  }

  String _formatMacroBoxValue(double? value) {
    if (value == null) return '-';
    return value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);
  }

  void _showMacroDetail(CatalogFood food) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          maxChildSize: 0.9,
          minChildSize: 0.45,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  Text(
                    food.nama,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (food.merek.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      food.merek,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nutrisi per 100g: ${food.kcal != null ? "${food.kcal!.toStringAsFixed(0)} kcal" : "N/A"}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const Divider(height: 20),
                        _macroRow('Protein', _formatMacro(food.protein)),
                        _macroRow('Karbohidrat', _formatMacro(food.karbo)),
                        _macroRow('Lemak', _formatMacro(food.lemak)),
                        _macroRow('Serat', _formatMacro(food.serat)),
                        _macroRow('Gula', _formatMacro(food.gula)),
                      ],
                    ),
                  ),
                  if (food.vitamin.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Vitamin',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: food.vitamin
                          .map(
                            (v) => Chip(
                              label: Text(
                                v,
                                style: const TextStyle(fontSize: 12),
                              ),
                              backgroundColor: AppColors.primarySoft,
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  if (food.mineral.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Mineral',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: food.mineral
                          .map(
                            (m) => Chip(
                              label: Text(
                                m,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.successDark,
                                ),
                              ),
                              backgroundColor: AppColors.successSoft,
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _macroRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildMacroBox({
    required String label,
    required double? value,
    required Color bgColor,
    required Color textColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _formatMacroBoxValue(value),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: textColor.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutriscoreStrip(String activeGrade) {
    const grades = ['A', 'B', 'C', 'D', 'E'];
    final upperGrade = activeGrade.toUpperCase();
    final semanticLabel = grades.contains(upperGrade)
        ? 'Nutri-Score $upperGrade'
        : 'Nutri-Score tidak tersedia';

    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: grades.map((grade) {
          final isActive = grade == upperGrade;
          return Container(
            margin: const EdgeInsets.only(left: 2),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              color: isActive ? _nutriscoreColor(grade) : Colors.grey.shade300,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              grade,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppThemeController>();
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final double cardExtent =
        300.0 + (textScale > 1.0 ? (textScale - 1.0) * 140.0 : 0.0);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBars(),
      body: RefreshIndicator(
        onRefresh: () => _fetchFoods(reset: true),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Food Catalog',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Search nutrition per 100 g across Indonesian & global foods.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: _onSearchSubmitted,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Cari makanan (contoh: nasi, mie, ayam)...',
                        prefixIcon: const Icon(
                          Icons.search,
                          color: Color(0xFF8C7326),
                        ),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  _onSearchSubmitted('');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: AppColors.surface,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide: const BorderSide(
                            color: Color(0xFFE0C878),
                            width: 1.5,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _categoryQueries.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final category = _categoryQueries.keys.elementAt(
                            index,
                          );
                          final isSelected = _selectedCategory == category;
                          return ChoiceChip(
                            label: Text(category),
                            selected: isSelected,
                            onSelected: (_) => _onCategorySelected(category),
                            selectedColor: AppColors.darkMode
                                ? AppColors.primary
                                : AppColors.textPrimary,
                            checkmarkColor: AppColors.darkMode
                                ? const Color(0xFF161511)
                                : Colors.white,
                            backgroundColor: AppColors.surface,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? AppColors.darkMode
                                        ? const Color(0xFF161511)
                                        : Colors.white
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                            shape: StadiumBorder(
                              side: BorderSide(
                                color: isSelected
                                    ? AppColors.darkMode
                                          ? AppColors.primary
                                          : AppColors.textPrimary
                                    : AppColors.border,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            _selectedCategory == 'All' &&
                                    _searchController.text.isEmpty
                                ? 'Showing ${_foods.length} of $_totalResults foods'
                                : '${_foods.length} results for "$_activeQuery"',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Open Food Facts',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (_isLoading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_errorMessage != null)
              SliverFillRemaining(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_errorMessage!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () => _fetchFoods(reset: true),
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (_foods.isEmpty)
              const SliverFillRemaining(
                child: Center(child: Text('Makanan tidak ditemukan.')),
              )
            else ...[
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 12.0;
                    const minCardWidth = 250.0;
                    final columns =
                        ((constraints.crossAxisExtent + spacing) /
                                (minCardWidth + spacing))
                            .floor()
                            .clamp(2, 4)
                            .toInt();
                    return SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: spacing,
                        crossAxisSpacing: spacing,
                        mainAxisExtent: cardExtent,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => _buildFoodCard(_foods[index]),
                        childCount: _foods.length,
                      ),
                    );
                  },
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Column(
                    children: [
                      if (_hasNext)
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: _isLoadingMore
                                ? null
                                : () => _fetchFoods(reset: false),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.surface,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: BorderSide(color: AppColors.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: _isLoadingMore
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    'Show more foods',
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        'Showing ${_foods.length} of $_totalResults results',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: BottomNavBar(currentIndex: 1),
    );
  }

  Widget _buildFoodCard(CatalogFood food) {
    final initial = food.nama.isNotEmpty ? food.nama[0].toUpperCase() : '?';

    return InkWell(
      onTap: () => _showMacroDetail(food),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 96,
                  width: double.infinity,
                  color: Colors.white,
                  child: food.gambar != null && food.gambar!.isNotEmpty
                      ? Image.network(
                          food.gambar!,
                          fit: BoxFit.contain,
                          cacheWidth: 512,
                          cacheHeight: 192,
                          errorBuilder: (_, _, _) => Center(
                            child: Text(
                              initial,
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF5C5338),
                              ),
                            ),
                          ),
                        )
                      : Center(
                          child: Text(
                            initial,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF5C5338),
                            ),
                          ),
                        ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      food.nama,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        height: 1.2,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (food.merek.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        food.merek,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _buildMacroBox(
                          label: 'Protein',
                          value: food.protein,
                          bgColor: AppColors.darkMode
                              ? const Color(0xFF263B2B)
                              : const Color(0xFFE3ECDC),
                          textColor: AppColors.darkMode
                              ? const Color(0xFFA5D6A7)
                              : const Color(0xFF2E5A27),
                        ),
                        const SizedBox(width: 5),
                        _buildMacroBox(
                          label: 'Karbo',
                          value: food.karbo,
                          bgColor: AppColors.darkMode
                              ? const Color(0xFF453816)
                              : const Color(0xFFF6E8BC),
                          textColor: AppColors.darkMode
                              ? const Color(0xFFFFD970)
                              : const Color(0xFF7A5600),
                        ),
                        const SizedBox(width: 5),
                        _buildMacroBox(
                          label: 'Lemak',
                          value: food.lemak,
                          bgColor: AppColors.darkMode
                              ? const Color(0xFF452522)
                              : const Color(0xFFF4DFDC),
                          textColor: AppColors.darkMode
                              ? const Color(0xFFFFA69A)
                              : const Color(0xFF8C2D25),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text.rich(
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: food.kcal != null
                                      ? food.kcal!.toStringAsFixed(0)
                                      : '-',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                TextSpan(
                                  text: ' kcal',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        _buildNutriscoreStrip(food.nutriscore),
                      ],
                    ),
                    const Spacer(),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => _showMacroDetail(food),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          side: const BorderSide(color: Color(0xFFD4AF37)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        child: Text(
                          'Lihat makro detail',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
