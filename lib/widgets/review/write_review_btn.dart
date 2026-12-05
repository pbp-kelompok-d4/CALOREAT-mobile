import 'package:caloreat_mobile/models/review.dart';
import 'package:caloreat_mobile/screens/reviews/reviews_form.dart';
import 'package:material_ui/material_ui.dart';

class WriteReviewBtn extends StatelessWidget {
  const WriteReviewBtn({super.key, this.onReviewCreated, this.token});

  final VoidCallback? onReviewCreated;
  final String? token;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return FloatingActionButton(
      tooltip: 'Write a review',
      shape: const CircleBorder(),
      backgroundColor: colorScheme.primary,
      foregroundColor: colorScheme.onPrimary,
      onPressed: () async {
        final created = await Navigator.push<Review>(
          context,
          MaterialPageRoute(builder: (context) => ReviewsForm(token: token)),
        );
        if (created != null) {
          onReviewCreated?.call();
        }
      },
      child: const Icon(Icons.add, size: 28),
    );
  }
}
