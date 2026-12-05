import 'package:caloreat_mobile/models/review.dart';
import 'package:caloreat_mobile/screens/reviews/reviews_form.dart';
import 'package:material_ui/material_ui.dart';

class WriteReviewBtn extends StatelessWidget {
  const WriteReviewBtn({super.key, this.onReviewCreated, this.token});

  final VoidCallback? onReviewCreated;
  final String? token;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: SizedBox(
        width: double.infinity,
        height: 40,
        child: FilledButton(
          onPressed: () async {
            final created = await Navigator.push<Review>(
              context,
              MaterialPageRoute(
                builder: (context) => ReviewsForm(token: token),
              ),
            );
            if (created != null) {
              onReviewCreated?.call();
            }
          },
          style: ButtonStyle(
            backgroundColor: WidgetStatePropertyAll<Color?>(
              Theme.of(context).colorScheme.primary,
            ),
          ),
          child: Text(
            'Write a review',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ),
    );
  }
}
