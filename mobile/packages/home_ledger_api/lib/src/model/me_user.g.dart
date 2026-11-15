// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'me_user.dart';

// **************************************************************************
// CopyWithGenerator
// **************************************************************************

abstract class _$MeUserCWProxy {
  MeUser id(String id);

  MeUser email(String? email);

  MeUser emailVerified(bool emailVerified);

  MeUser hasGoogle(bool hasGoogle);

  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `MeUser(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// MeUser(...).copyWith(id: 12, name: "My name")
  /// ````
  MeUser call({String id, String? email, bool emailVerified, bool hasGoogle});
}

/// Proxy class for `copyWith` functionality. This is a callable class and can be used as follows: `instanceOfMeUser.copyWith(...)`. Additionally contains functions for specific fields e.g. `instanceOfMeUser.copyWith.fieldName(...)`
class _$MeUserCWProxyImpl implements _$MeUserCWProxy {
  const _$MeUserCWProxyImpl(this._value);

  final MeUser _value;

  @override
  MeUser id(String id) => this(id: id);

  @override
  MeUser email(String? email) => this(email: email);

  @override
  MeUser emailVerified(bool emailVerified) =>
      this(emailVerified: emailVerified);

  @override
  MeUser hasGoogle(bool hasGoogle) => this(hasGoogle: hasGoogle);

  @override
  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `MeUser(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// MeUser(...).copyWith(id: 12, name: "My name")
  /// ````
  MeUser call({
    Object? id = const $CopyWithPlaceholder(),
    Object? email = const $CopyWithPlaceholder(),
    Object? emailVerified = const $CopyWithPlaceholder(),
    Object? hasGoogle = const $CopyWithPlaceholder(),
  }) {
    return MeUser(
      id: id == const $CopyWithPlaceholder()
          ? _value.id
          // ignore: cast_nullable_to_non_nullable
          : id as String,
      email: email == const $CopyWithPlaceholder()
          ? _value.email
          // ignore: cast_nullable_to_non_nullable
          : email as String?,
      emailVerified: emailVerified == const $CopyWithPlaceholder()
          ? _value.emailVerified
          // ignore: cast_nullable_to_non_nullable
          : emailVerified as bool,
      hasGoogle: hasGoogle == const $CopyWithPlaceholder()
          ? _value.hasGoogle
          // ignore: cast_nullable_to_non_nullable
          : hasGoogle as bool,
    );
  }
}

extension $MeUserCopyWith on MeUser {
  /// Returns a callable class that can be used as follows: `instanceOfMeUser.copyWith(...)` or like so:`instanceOfMeUser.copyWith.fieldName(...)`.
  // ignore: library_private_types_in_public_api
  _$MeUserCWProxy get copyWith => _$MeUserCWProxyImpl(this);
}

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MeUser _$MeUserFromJson(Map<String, dynamic> json) =>
    $checkedCreate('MeUser', json, ($checkedConvert) {
      $checkKeys(
        json,
        requiredKeys: const ['id', 'email', 'emailVerified', 'hasGoogle'],
      );
      final val = MeUser(
        id: $checkedConvert('id', (v) => v as String),
        email: $checkedConvert('email', (v) => v as String?),
        emailVerified: $checkedConvert('emailVerified', (v) => v as bool),
        hasGoogle: $checkedConvert('hasGoogle', (v) => v as bool),
      );
      return val;
    });

Map<String, dynamic> _$MeUserToJson(MeUser instance) => <String, dynamic>{
  'id': instance.id,
  'email': instance.email,
  'emailVerified': instance.emailVerified,
  'hasGoogle': instance.hasGoogle,
};
