import 'package:caloreat_mobile/models/review.dart';
import 'package:caloreat_mobile/services/api_client.dart';
import 'package:caloreat_mobile/widgets/app_bar.dart';
import 'package:caloreat_mobile/widgets/bottom_navbar.dart';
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
      body: const Center(child: Text('Reviews Page')),
      bottomNavigationBar: const BottomNavBar(currentIndex: 4),
    );
  }
}
