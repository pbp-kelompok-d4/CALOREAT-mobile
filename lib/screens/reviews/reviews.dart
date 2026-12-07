import 'package:caloreat_mobile/models/review.dart';
import 'package:caloreat_mobile/services/api_client.dart';
import 'package:caloreat_mobile/widgets/app_bar.dart';
import 'package:caloreat_mobile/widgets/bottom_navbar.dart';
import 'package:caloreat_mobile/widgets/review/review_card.dart';
import 'package:caloreat_mobile/widgets/review/review_star_filter.dart';
import 'package:caloreat_mobile/widgets/review/review_summary_dashboard.dart';
import 'package:caloreat_mobile/widgets/review/write_review_btn.dart';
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
    _reviewFuture = context.read<ApiClient>().getReviews();
  }

  Future<void> _reload() async {
    final future = context.read<ApiClient>().getReviews();
    setState(() {
      _reviewFuture = future;
    });
    try {
      await future;
    } catch (_) {
      // Handled by FutureBuilder's error branch.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBars(),
      bottomNavigationBar: const BottomNavBar(currentIndex: 4),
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
            final filteredReviews = _selectedStar == null
                ? reviews
                : reviews
                      .where(
                        (review) =>
                            ReviewSummaryDashboard.parseRating(review.star) ==
                            _selectedStar,
                      )
                      .toList();

            return RefreshIndicator(
              displacement: 56,
              onRefresh: _reload,
              child: ListView.builder(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
                itemCount: filteredReviews.isEmpty
                    ? 3
                    : filteredReviews.length + 2,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return ReviewSummaryDashboard(reviews: reviews);
                  }
                  if (index == 1) {
                    return ReviewStarFilter(
                      selectedStar: _selectedStar,
                      onSelected: (star) {
                        if (_selectedStar == star) return;
                        setState(() {
                          _selectedStar = star;
                        });
                      },
                    );
                  }
                  if (filteredReviews.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 32,
                      ),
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
                    );
                  }
                  final review = filteredReviews[index - 2];
                  return ReviewCard(review: review);
                },
              ),
            );
          }
          if (snapshot.hasError) {
            return RefreshIndicator(
              displacement: 56,
              onRefresh: _reload,
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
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
                            Text(
                              '${snapshot.error}',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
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
