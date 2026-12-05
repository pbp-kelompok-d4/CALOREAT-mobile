import 'package:material_ui/material_ui.dart';

void showReviewSnackBar(
  BuildContext context, {
  required String message,
  SnackBarAction? action,
}) {
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message), action: action));
}
