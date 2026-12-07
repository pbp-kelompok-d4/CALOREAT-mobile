import 'package:json_annotation/json_annotation.dart';

part 'user.g.dart';

/// Authenticated user returned by `/api/v1/auth/me/`.
@JsonSerializable(fieldRename: FieldRename.snake)
class User {
  const User({this.name = '', this.email = '', this.isAdmin = false});

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);

  @JsonKey(defaultValue: '')
  final String name;

  @JsonKey(defaultValue: '')
  final String email;

  @JsonKey(defaultValue: false)
  final bool isAdmin;

  Map<String, dynamic> toJson() => _$UserToJson(this);
}
