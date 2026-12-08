import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/models/review.dart';
import 'package:caloreat_mobile/services/api_client.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:caloreat_mobile/widgets/review/review_card.dart';
import 'package:caloreat_mobile/widgets/review/review_filter_header.dart';
import 'package:caloreat_mobile/widgets/review/review_summary_dashboard.dart';
import 'package:caloreat_mobile/widgets/review/write_review_btn.dart';
import 'package:caloreat_mobile/widgets/snack_bar.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class ReviewsPage extends StatefulWidget {
  const ReviewsPage({super.key});

  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  late Future<List<Review>> _reviewFuture;
  int? _selectedStar;

  @override
  void initState() {
    super.initState();
    _reviewFuture = context.read<ApiClient>().getReviews(
      token: context.read<AuthState>().token,
    );
  }

  Future<void> _reload() async {
    HapticFeedback.mediumImpact();
    final apiClient = context.read<ApiClient>();
    final future = apiClient.getReviews(token: context.read<AuthState>().token);
    setState(() {
      _reviewFuture = future;
    });
    try {
      await future;
      if (mounted && apiClient.isReviewsOffline) {
        showReviewSnackBar(
          context,
          message: 'Could not reach the server. Check your connection.',
        );
      }
    } catch (_) {
      // Handled by FutureBuilder's error branch.
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppThemeController>();
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () {
            HapticFeedback.mediumImpact();
            Navigator.maybePop(context);
          },
        ),
        title: const Text('Reviews'),
        actions: [
          FutureBuilder(
            future: _reviewFuture,
            builder: (context, _) => context.read<ApiClient>().isReviewsOffline
                ? Padding(
                    padding: EdgeInsets.only(right: 24),
                    child: Icon(
                      Icons.cloud_off_rounded,
                      color: AppColors.danger,
                      semanticLabel: 'Offline',
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButton: WriteReviewBtn(onReviewCreated: _reload),
      body: FutureBuilder<List<Review>>(
        future: _reviewFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasData) {
            final reviews = snapshot.data ?? const <Review>[];
            final matchingReviews = _selectedStar == null
                ? reviews
                : reviews
                      .where((review) => review.rating == _selectedStar)
                      .toList();
            final filteredReviews = <Review>[
              ...matchingReviews.where((review) => review.canEdit),
              ...matchingReviews.where((review) => !review.canEdit),
            ];

            final filterBarHeight =
                MediaQuery.textScalerOf(context).scale(14) + 46;

            return RefreshIndicator(
              displacement: 56,
              onRefresh: _reload,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                    sliver: SliverToBoxAdapter(
                      child: ReviewSummaryDashboard(reviews: reviews),
                    ),
                  ),
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: ReviewFilterHeaderDelegate(
                      height: filterBarHeight,
                      backgroundColor: Theme.of(
                        context,
                      ).scaffoldBackgroundColor,
                      selectedStar: _selectedStar,
                      onSelected: (star) {
                        if (_selectedStar == star) return;
                        setState(() {
                          _selectedStar = star;
                        });
                      },
                    ),
                  ),
                  if (filteredReviews.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 32, 24, 88),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _selectedStar == null
                                    ? 'No reviews yet.'
                                    : 'No $_selectedStar-star reviews yet.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              if (_selectedStar != null) ...[
                                const SizedBox(height: 12),
                                OutlinedButton(
                                  onPressed: () {
                                    setState(() {
                                      _selectedStar = null;
                                    });
                                  },
                                  child: const Text('Show all reviews'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
                      sliver: SliverList.builder(
                        itemCount: filteredReviews.length,
                        itemBuilder: (context, index) {
                          final review = filteredReviews[index];
                          return ReviewCard(
                            key: review.id != null ? ValueKey(review.id) : null,
                            review: review,
                            onDeleted: _reload,
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          }
          if (snapshot.hasError) {
            return RefreshIndicator(
              displacement: 56,
              onRefresh: _reload,
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.cloud_off_outlined,
                              size: 40,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Could not load reviews',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Check your connection and try again.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: _reload,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }
          return const Center(child: CircularProgressIndicator());
        },
      ),
    );
  }
}
