//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:home_ledger_api/src/model/me.dart';
import 'package:copy_with_extension/copy_with_extension.dart';
import 'package:json_annotation/json_annotation.dart';

part 'auth_response.g.dart';

@CopyWith()
@JsonSerializable(
  checked: true,
  createToJson: true,
  disallowUnrecognizedKeys: false,
  explicitToJson: true,
)
class AuthResponse {
  /// Returns a new [AuthResponse] instance.
  AuthResponse({
    required this.accessToken,

    required this.accessTokenExpiresAt,

    required this.refreshToken,

    required this.refreshTokenExpiresAt,

    required this.isNewUser,

    required this.me,
  });

  /// JWT, 15 minutes. Send as `Authorization: Bearer <token>`.
  @JsonKey(name: r'accessToken', required: true, includeIfNull: false)
  final String accessToken;

  @JsonKey(name: r'accessTokenExpiresAt', required: true, includeIfNull: false)
  final DateTime accessTokenExpiresAt;

  /// Opaque, single use. Keep in secure storage.
  @JsonKey(name: r'refreshToken', required: true, includeIfNull: false)
  final String refreshToken;

  @JsonKey(name: r'refreshTokenExpiresAt', required: true, includeIfNull: false)
  final DateTime refreshTokenExpiresAt;

  /// True on first sign-in; the app shows onboarding
  @JsonKey(name: r'isNewUser', required: true, includeIfNull: false)
  final bool isNewUser;

  @JsonKey(name: r'me', required: true, includeIfNull: false)
  final Me me;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthResponse &&
          other.accessToken == accessToken &&
          other.accessTokenExpiresAt == accessTokenExpiresAt &&
          other.refreshToken == refreshToken &&
          other.refreshTokenExpiresAt == refreshTokenExpiresAt &&
          other.isNewUser == isNewUser &&
          other.me == me;

  @override
  int get hashCode =>
      accessToken.hashCode +
      accessTokenExpiresAt.hashCode +
      refreshToken.hashCode +
      refreshTokenExpiresAt.hashCode +
      isNewUser.hashCode +
      me.hashCode;

  factory AuthResponse.fromJson(Map<String, dynamic> json) =>
      _$AuthResponseFromJson(json);

  Map<String, dynamic> toJson() => _$AuthResponseToJson(this);

  @override
  String toString() {
    return toJson().toString();
  }
}
