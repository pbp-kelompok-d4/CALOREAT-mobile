import 'package:caloreat_mobile/models/review.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Review JSON serialization', () {
    test('fromJson parses full DRF ReviewsSerializer payload', () {
      final json = <String, dynamic>{
        'id': '550e8400-e29b-41d4-a716-446655440000',
        'customer_name': 'Budi',
        'profile_picture': 'https://example.com/avatar.png',
        'star': '★★★★☆',
        'content': 'Helpful calorie tracker.',
        'date': '30 Nov 2026',
        'can_edit': true,
        'can_delete': true,
      };

      final review = Review.fromJson(json);

      expect(review.id, '550e8400-e29b-41d4-a716-446655440000');
      expect(review.customerName, 'Budi');
      expect(review.profilePicture, 'https://example.com/avatar.png');
      expect(review.star, '★★★★☆');
      expect(review.content, 'Helpful calorie tracker.');
      expect(review.date, '30 Nov 2026');
      expect(review.canEdit, isTrue);
      expect(review.canDelete, isTrue);
    });

    test(
      'fromJson applies defaults when optional read-only fields are absent',
      () {
        final review = Review.fromJson(<String, dynamic>{
          'star': '★★★★★',
          'content': 'Great app!',
        });

        expect(review.id, isNull);
        expect(review.customerName, '');
        expect(review.profilePicture, '');
        expect(review.date, '');
        expect(review.canEdit, isFalse);
        expect(review.canDelete, isFalse);
      },
    );

    test('toJson only includes writable DRF fields (star and content)', () {
      const review = Review(
        id: '550e8400-e29b-41d4-a716-446655440000',
        customerName: 'Budi',
        profilePicture: 'https://example.com/avatar.png',
        star: '★★★★★',
        content: 'Super accurate and easy to use.',
        date: '30 Nov 2026',
        canEdit: true,
        canDelete: true,
      );

      expect(review.toJson(), <String, dynamic>{
        'star': '★★★★★',
        'content': 'Super accurate and easy to use.',
      });
    });
  });
}
