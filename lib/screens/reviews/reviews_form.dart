import 'package:caloreat_mobile/main.dart';
import 'package:caloreat_mobile/models/review.dart';
import 'package:caloreat_mobile/services/api_client.dart';
import 'package:caloreat_mobile/services/auth_state.dart';
import 'package:caloreat_mobile/widgets/review/star_rating_picker.dart';
import 'package:caloreat_mobile/widgets/snack_bar.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class ReviewsForm extends StatefulWidget {
  const ReviewsForm({super.key, this.token});

  final String? token;

  @override
  State<ReviewsForm> createState() => _ReviewsFormState();
}

class _ReviewsFormState extends State<ReviewsForm> {
  final _formKey = GlobalKey<FormState>();

  bool _isSubmitting = false;

  int _rating = 5;
  String _reviewsContent = '';

  String get selectedStarString => StarRatingPicker.toStarString(_rating);

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true) return;
    final token = (widget.token != null && widget.token!.isNotEmpty)
        ? widget.token
        : context.read<AuthState>().token;
    if (token == null || token.isEmpty) {
      showReviewSnackBar(
        context,
        message: 'Please log in first to submit a review.',
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final newReview = Review(
      content: _reviewsContent.trim(),
      star: selectedStarString,
    );

    try {
      final created = await context.read<ApiClient>().createReview(
        newReview,
        token: token,
      );
      if (!mounted) return;

      showReviewSnackBar(context, message: 'Review submitted successfully.');
      Navigator.pop(context, created);
    } on ApiException catch (e) {
      if (!mounted) return;

      final message = switch (e.statusCode) {
        401 => 'Session expired. Please log in again.',
        403 => 'Admin accounts cannot submit reviews.',
        409 =>
          'You already submitted a review. Delete it before adding a new one.',
        400 => 'Invalid review input. Please check your text and rating.',
        _ => 'Failed to submit review (${e.statusCode}).',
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
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppThemeController>();
    final onPrimaryColor = AppColors.darkMode
        ? const Color(0xFF211F1A)
        : AppColors.textPrimary;

    return PopScope(
      canPop: !_isSubmitting,
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(
            onPressed: _isSubmitting
                ? null
                : () {
                    HapticFeedback.mediumImpact();
                    Navigator.maybePop(context);
                  },
          ),
          title: const Text('Add New Reviews'),
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Share your experience',
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                fontSize: 30,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tell others what you like about Caloreat or what could be better.',
                          style: Theme.of(
                            context,
                          ).textTheme.bodyMedium?.copyWith(fontSize: 16),
                        ),
                        const SizedBox(height: 20),
                        StarRatingPicker(
                          rating: _rating,
                          enabled: !_isSubmitting,
                          onChanged: (value) {
                            setState(() {
                              _rating = value;
                            });
                          },
                        ),
                        const SizedBox(height: 20),
                        TextFormField(
                          enabled: !_isSubmitting,
                          minLines: 6,
                          maxLines: null,
                          maxLength: 500,
                          keyboardType: TextInputType.multiline,
                          textAlignVertical: TextAlignVertical.top,
                          decoration: InputDecoration(
                            hintText: 'Your review here!',
                            labelText: 'Your review',
                            counterText: '${_reviewsContent.length} / 500',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onChanged: (String value) {
                            setState(() {
                              _reviewsContent = value;
                            });
                          },
                          validator: (String? value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Review cannot be empty!';
                            } else if (value.length > 500) {
                              return 'Review cannot be that long!';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      disabledBackgroundColor: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.5),
                      foregroundColor: onPrimaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: _isSubmitting
                        ? null
                        : () {
                            HapticFeedback.mediumImpact();
                            _submit();
                          },
                    child: _isSubmitting
                        ? SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: onPrimaryColor,
                            ),
                          )
                        : Text(
                            'Submit Review',
                            style: TextStyle(
                              color: onPrimaryColor,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
