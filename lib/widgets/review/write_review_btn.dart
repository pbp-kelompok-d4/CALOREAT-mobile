import 'package:caloreat_mobile/screens/reviews/reviews_form.dart';
import 'package:material_ui/material_ui.dart';

class WriteReviewBtn extends StatelessWidget {
  const WriteReviewBtn({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: SizedBox(
        width: double.infinity,
        height: 40,
        child: FilledButton(
          onPressed: () => {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ReviewsForm()),
            ),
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
