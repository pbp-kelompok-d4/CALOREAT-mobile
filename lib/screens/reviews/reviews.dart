import 'package:caloreat_mobile/models/review.dart';
import 'package:caloreat_mobile/services/api_client.dart';
import 'package:caloreat_mobile/widgets/app_bar.dart';
import 'package:caloreat_mobile/widgets/bottom_navbar.dart';
import 'package:caloreat_mobile/widgets/review/review_card.dart';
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
            return RefreshIndicator(
              displacement: 56,
              onRefresh: _reload,
              child: ListView.builder(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
                itemCount: reviews.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return ReviewSummaryDashboard(reviews: reviews);
                  }
                  final review = reviews[index - 1];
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
