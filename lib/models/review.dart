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

  Map<String, dynamic> toJson() => _$ReviewToJson(this);
}
