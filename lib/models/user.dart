import 'package:json_annotation/json_annotation.dart';

part 'user.g.dart';

/// Authenticated user returned by the CALOREAT Django REST Framework API
/// (`/api/v1/auth/me/`).
@JsonSerializable(fieldRename: FieldRename.snake)
class User {
  const User({
    required this.id,
    required this.username,
    this.email = '',
    this.isStaff = false,
    this.isSuperuser = false,
  });

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);

  /// Django may send the primary key as an int or a string, so normalize it.
  @JsonKey(fromJson: _readId)
  final String id;

  @JsonKey(defaultValue: '')
  final String username;

  @JsonKey(defaultValue: '')
  final String email;

  @JsonKey(defaultValue: false)
  final bool isStaff;

  @JsonKey(defaultValue: false)
  final bool isSuperuser;

  static String _readId(Object? value) => value?.toString() ?? '';

  Map<String, dynamic> toJson() => _$UserToJson(this);
}
