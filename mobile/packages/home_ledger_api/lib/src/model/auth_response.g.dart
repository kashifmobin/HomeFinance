// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_response.dart';

// **************************************************************************
// CopyWithGenerator
// **************************************************************************

abstract class _$AuthResponseCWProxy {
  AuthResponse accessToken(String accessToken);

  AuthResponse accessTokenExpiresAt(DateTime accessTokenExpiresAt);

  AuthResponse refreshToken(String refreshToken);

  AuthResponse refreshTokenExpiresAt(DateTime refreshTokenExpiresAt);

  AuthResponse isNewUser(bool isNewUser);

  AuthResponse me(Me me);

  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `AuthResponse(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// AuthResponse(...).copyWith(id: 12, name: "My name")
  /// ````
  AuthResponse call({
    String accessToken,
    DateTime accessTokenExpiresAt,
    String refreshToken,
    DateTime refreshTokenExpiresAt,
    bool isNewUser,
    Me me,
  });
}

/// Proxy class for `copyWith` functionality. This is a callable class and can be used as follows: `instanceOfAuthResponse.copyWith(...)`. Additionally contains functions for specific fields e.g. `instanceOfAuthResponse.copyWith.fieldName(...)`
class _$AuthResponseCWProxyImpl implements _$AuthResponseCWProxy {
  const _$AuthResponseCWProxyImpl(this._value);

  final AuthResponse _value;

  @override
  AuthResponse accessToken(String accessToken) =>
      this(accessToken: accessToken);

  @override
  AuthResponse accessTokenExpiresAt(DateTime accessTokenExpiresAt) =>
      this(accessTokenExpiresAt: accessTokenExpiresAt);

  @override
  AuthResponse refreshToken(String refreshToken) =>
      this(refreshToken: refreshToken);

  @override
  AuthResponse refreshTokenExpiresAt(DateTime refreshTokenExpiresAt) =>
      this(refreshTokenExpiresAt: refreshTokenExpiresAt);

  @override
  AuthResponse isNewUser(bool isNewUser) => this(isNewUser: isNewUser);

  @override
  AuthResponse me(Me me) => this(me: me);

  @override
  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `AuthResponse(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// AuthResponse(...).copyWith(id: 12, name: "My name")
  /// ````
  AuthResponse call({
    Object? accessToken = const $CopyWithPlaceholder(),
    Object? accessTokenExpiresAt = const $CopyWithPlaceholder(),
    Object? refreshToken = const $CopyWithPlaceholder(),
    Object? refreshTokenExpiresAt = const $CopyWithPlaceholder(),
    Object? isNewUser = const $CopyWithPlaceholder(),
    Object? me = const $CopyWithPlaceholder(),
  }) {
    return AuthResponse(
      accessToken: accessToken == const $CopyWithPlaceholder()
          ? _value.accessToken
          // ignore: cast_nullable_to_non_nullable
          : accessToken as String,
      accessTokenExpiresAt: accessTokenExpiresAt == const $CopyWithPlaceholder()
          ? _value.accessTokenExpiresAt
          // ignore: cast_nullable_to_non_nullable
          : accessTokenExpiresAt as DateTime,
      refreshToken: refreshToken == const $CopyWithPlaceholder()
          ? _value.refreshToken
          // ignore: cast_nullable_to_non_nullable
          : refreshToken as String,
      refreshTokenExpiresAt:
          refreshTokenExpiresAt == const $CopyWithPlaceholder()
          ? _value.refreshTokenExpiresAt
          // ignore: cast_nullable_to_non_nullable
          : refreshTokenExpiresAt as DateTime,
      isNewUser: isNewUser == const $CopyWithPlaceholder()
          ? _value.isNewUser
          // ignore: cast_nullable_to_non_nullable
          : isNewUser as bool,
      me: me == const $CopyWithPlaceholder()
          ? _value.me
          // ignore: cast_nullable_to_non_nullable
          : me as Me,
    );
  }
}

extension $AuthResponseCopyWith on AuthResponse {
  /// Returns a callable class that can be used as follows: `instanceOfAuthResponse.copyWith(...)` or like so:`instanceOfAuthResponse.copyWith.fieldName(...)`.
  // ignore: library_private_types_in_public_api
  _$AuthResponseCWProxy get copyWith => _$AuthResponseCWProxyImpl(this);
}

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AuthResponse _$AuthResponseFromJson(Map<String, dynamic> json) =>
    $checkedCreate('AuthResponse', json, ($checkedConvert) {
      $checkKeys(
        json,
        requiredKeys: const [
          'accessToken',
          'accessTokenExpiresAt',
          'refreshToken',
          'refreshTokenExpiresAt',
          'isNewUser',
          'me',
        ],
      );
      final val = AuthResponse(
        accessToken: $checkedConvert('accessToken', (v) => v as String),
        accessTokenExpiresAt: $checkedConvert(
          'accessTokenExpiresAt',
          (v) => DateTime.parse(v as String),
        ),
        refreshToken: $checkedConvert('refreshToken', (v) => v as String),
        refreshTokenExpiresAt: $checkedConvert(
          'refreshTokenExpiresAt',
          (v) => DateTime.parse(v as String),
        ),
        isNewUser: $checkedConvert('isNewUser', (v) => v as bool),
        me: $checkedConvert(
          'me',
          (v) => Me.fromJson(v as Map<String, dynamic>),
        ),
      );
      return val;
    });

Map<String, dynamic> _$AuthResponseToJson(AuthResponse instance) =>
    <String, dynamic>{
      'accessToken': instance.accessToken,
      'accessTokenExpiresAt': instance.accessTokenExpiresAt.toIso8601String(),
      'refreshToken': instance.refreshToken,
      'refreshTokenExpiresAt': instance.refreshTokenExpiresAt.toIso8601String(),
      'isNewUser': instance.isNewUser,
      'me': instance.me.toJson(),
    };
