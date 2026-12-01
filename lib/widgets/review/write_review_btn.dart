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
          onPressed: null,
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
