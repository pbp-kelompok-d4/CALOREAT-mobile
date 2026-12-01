import 'package:caloreat_mobile/models/review.dart';
import 'package:caloreat_mobile/services/api_client.dart';
import 'package:caloreat_mobile/widgets/app_bar.dart';
import 'package:caloreat_mobile/widgets/bottom_navbar.dart';
import 'package:caloreat_mobile/widgets/review/review_card.dart';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBars(),
      bottomNavigationBar: const BottomNavBar(currentIndex: 4),
      body: Center(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WriteReviewBtn(),
            const SizedBox(height: 5),
            // Reviews list
            Expanded(
              child: FutureBuilder<List<Review>>(
                future: _reviewFuture,
                builder: (context, snapshot) {
                  if (snapshot.hasData) {
                    final reviews = snapshot.data ?? const <Review>[];
                    return ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(12),
                      itemCount: reviews.length,
                      itemBuilder: (context, index) {
                        final review = reviews[index];
                        return ReviewCard(review: review);
                      },
                    );
                  } else if (snapshot.hasError) {
                    return Text('${snapshot.error}');
                  }
                  return const CircularProgressIndicator();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
