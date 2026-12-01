import 'package:caloreat_mobile/models/review.dart';
import 'package:flutter/material.dart';

class ReviewCard extends  StatelessWidget {
  const ReviewCard({super.key, required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(12),
      color: Theme.of(context).cardColor,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              review.customerName,
              style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                fontWeight: FontWeight.bold
              )
            ),
            const SizedBox(height: 8),
            Text(review.content),
          ],
        )
      )
    );
  }
}