import 'package:json_annotation/json_annotation.dart';

part 'user.g.dart';

/// Authenticated user returned by `/api/v1/auth/me/`.
@JsonSerializable()
class User {
  const User({this.name = '', this.email = ''});

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);

  @JsonKey(defaultValue: '')
  final String name;

  @JsonKey(defaultValue: '')
  final String email;

  Map<String, dynamic> toJson() => _$UserToJson(this);
}
