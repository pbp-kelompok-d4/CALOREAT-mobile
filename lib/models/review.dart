import 'package:json_annotation/json_annotation.dart';

part 'review.g.dart';

/// User review synchronized with the CALOREAT Django REST Framework API
/// (`/api/v1/reviews/`).
@JsonSerializable(fieldRename: FieldRename.snake)
class Review {
  const Review({
    required this.star,
    required this.content,
    this.id,
    this.customerName = '',
    this.profilePicture = '',
    this.date = '',
    this.canEdit = false,
    this.canDelete = false,
  });

  factory Review.fromJson(Map<String, dynamic> json) => _$ReviewFromJson(json);

  @JsonKey(includeToJson: false)
  final String? id;

  @JsonKey(includeToJson: false, defaultValue: '')
  final String customerName;

  @JsonKey(includeToJson: false, defaultValue: '')
  final String profilePicture;

  final String star;
  final String content;

  @JsonKey(includeToJson: false, defaultValue: '')
  final String date;

  @JsonKey(includeToJson: false, defaultValue: false)
  final bool canEdit;

  @JsonKey(includeToJson: false, defaultValue: false)
  final bool canDelete;

  static const int maxStars = 5;
  static const int _filledStarRune = 0x2605; // '★'

  static int parseStarRating(String star) {
    var count = 0;
    for (final rune in star.runes) {
      if (rune == _filledStarRune) {
        count++;
      }
    }
    return count.clamp(0, maxStars);
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  int get rating => parseStarRating(star);

  Map<String, dynamic> toJson() => _$ReviewToJson(this);
}
