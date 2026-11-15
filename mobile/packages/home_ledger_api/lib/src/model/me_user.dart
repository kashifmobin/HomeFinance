//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:copy_with_extension/copy_with_extension.dart';
import 'package:json_annotation/json_annotation.dart';

part 'me_user.g.dart';

@CopyWith()
@JsonSerializable(
  checked: true,
  createToJson: true,
  disallowUnrecognizedKeys: false,
  explicitToJson: true,
)
class MeUser {
  /// Returns a new [MeUser] instance.
  MeUser({
    required this.id,

    required this.email,

    required this.emailVerified,

    required this.hasGoogle,
  });

  @JsonKey(name: r'id', required: true, includeIfNull: false)
  final String id;

  @JsonKey(name: r'email', required: true, includeIfNull: true)
  final String? email;

  @JsonKey(name: r'emailVerified', required: true, includeIfNull: false)
  final bool emailVerified;

  @JsonKey(name: r'hasGoogle', required: true, includeIfNull: false)
  final bool hasGoogle;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MeUser &&
          other.id == id &&
          other.email == email &&
          other.emailVerified == emailVerified &&
          other.hasGoogle == hasGoogle;

  @override
  int get hashCode =>
      id.hashCode +
      (email == null ? 0 : email.hashCode) +
      emailVerified.hashCode +
      hasGoogle.hashCode;

  factory MeUser.fromJson(Map<String, dynamic> json) => _$MeUserFromJson(json);

  Map<String, dynamic> toJson() => _$MeUserToJson(this);

  @override
  String toString() {
    return toJson().toString();
  }
}
