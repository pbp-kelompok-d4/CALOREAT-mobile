import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/services/api_client.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:caloreat_mobile/widgets/snack_bar.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class DeleteReviewBtn extends StatefulWidget {
  const DeleteReviewBtn({super.key, required this.reviewId, this.onDeleted});

  final String reviewId;
  final VoidCallback? onDeleted;

  @override
  State<DeleteReviewBtn> createState() => _DeleteReviewBtnState();
}

class _DeleteReviewBtnState extends State<DeleteReviewBtn> {
  bool _isDeleting = false;

  Future<void> _confirmAndDelete() async {
    if (_isDeleting) return;
    HapticFeedback.mediumImpact();
    final reviewId = widget.reviewId;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete review?'),
        content: const Text('Delete this review?'),
        backgroundColor: AppColors.background,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final token = context.read<AuthState>().token;
    if (token == null || token.isEmpty) {
      showReviewSnackBar(
        context,
        message: 'Please log in first to delete a review.',
      );
      return;
    }

    setState(() {
      _isDeleting = true;
    });

    try {
      await context.read<ApiClient>().deleteReview(reviewId, token: token);
      if (!mounted) return;

      showReviewSnackBar(context, message: 'Review deleted.');
      widget.onDeleted?.call();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 404) {
        showReviewSnackBar(context, message: 'Review was already deleted.');
        widget.onDeleted?.call();
        return;
      }
      final message = switch (e.statusCode) {
        401 => 'Session expired. Please log in again.',
        403 => 'You do not have permission to delete this review.',
        _ => 'Failed to delete review (${e.statusCode}).',
      };
      showReviewSnackBar(context, message: message);
    } catch (_) {
      if (!mounted) return;
      showReviewSnackBar(
        context,
        message: 'Could not reach the server. Check your connection.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: _isDeleting ? null : _confirmAndDelete,
      icon: _isDeleting
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.danger,
              ),
            )
          : const Icon(Icons.delete),
      color: AppColors.danger,
      tooltip: 'Delete review',
    );
  }
}
