import 'package:caloreat_mobile/config.dart';
import 'package:caloreat_mobile/models/review.dart';
import 'package:caloreat_mobile/screens/auth.dart';
import 'package:caloreat_mobile/screens/reviews/reviews_form.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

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
        final authToken = context.read<AuthState>().token;
        final effectiveToken = (token != null && token!.isNotEmpty)
            ? token!
            : (authToken != null && authToken.isNotEmpty)
            ? authToken
            : devToken;

        if (effectiveToken.isEmpty) {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AuthPage()),
          );
          return;
        }

        final created = await Navigator.push<Review>(
          context,
          MaterialPageRoute(
            builder: (context) => ReviewsForm(token: effectiveToken),
          ),
        );
        if (created != null) {
          onReviewCreated?.call();
        }
      },
      child: const Icon(Icons.add, size: 28),
    );
  }
}
