// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile.dart';

// **************************************************************************
// CopyWithGenerator
// **************************************************************************

abstract class _$ProfileCWProxy {
  Profile id(String id);

  Profile kind(ProfileKindEnum kind);

  Profile displayName(String displayName);

  Profile avatar(String? avatar);

  Profile birthDate(String? birthDate);

  Profile currency(String currency);

  Profile locale(Locale locale);

  Profile updatedAt(DateTime updatedAt);

  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `Profile(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// Profile(...).copyWith(id: 12, name: "My name")
  /// ````
  Profile call({
    String id,
    ProfileKindEnum kind,
    String displayName,
    String? avatar,
    String? birthDate,
    String currency,
    Locale locale,
    DateTime updatedAt,
  });
}

/// Proxy class for `copyWith` functionality. This is a callable class and can be used as follows: `instanceOfProfile.copyWith(...)`. Additionally contains functions for specific fields e.g. `instanceOfProfile.copyWith.fieldName(...)`
class _$ProfileCWProxyImpl implements _$ProfileCWProxy {
  const _$ProfileCWProxyImpl(this._value);

  final Profile _value;

  @override
  Profile id(String id) => this(id: id);

  @override
  Profile kind(ProfileKindEnum kind) => this(kind: kind);

  @override
  Profile displayName(String displayName) => this(displayName: displayName);

  @override
  Profile avatar(String? avatar) => this(avatar: avatar);

  @override
  Profile birthDate(String? birthDate) => this(birthDate: birthDate);

  @override
  Profile currency(String currency) => this(currency: currency);

  @override
  Profile locale(Locale locale) => this(locale: locale);

  @override
  Profile updatedAt(DateTime updatedAt) => this(updatedAt: updatedAt);

  @override
  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `Profile(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// Profile(...).copyWith(id: 12, name: "My name")
  /// ````
  Profile call({
    Object? id = const $CopyWithPlaceholder(),
    Object? kind = const $CopyWithPlaceholder(),
    Object? displayName = const $CopyWithPlaceholder(),
    Object? avatar = const $CopyWithPlaceholder(),
    Object? birthDate = const $CopyWithPlaceholder(),
    Object? currency = const $CopyWithPlaceholder(),
    Object? locale = const $CopyWithPlaceholder(),
    Object? updatedAt = const $CopyWithPlaceholder(),
  }) {
    return Profile(
      id: id == const $CopyWithPlaceholder()
          ? _value.id
          // ignore: cast_nullable_to_non_nullable
          : id as String,
      kind: kind == const $CopyWithPlaceholder()
          ? _value.kind
          // ignore: cast_nullable_to_non_nullable
          : kind as ProfileKindEnum,
      displayName: displayName == const $CopyWithPlaceholder()
          ? _value.displayName
          // ignore: cast_nullable_to_non_nullable
          : displayName as String,
      avatar: avatar == const $CopyWithPlaceholder()
          ? _value.avatar
          // ignore: cast_nullable_to_non_nullable
          : avatar as String?,
      birthDate: birthDate == const $CopyWithPlaceholder()
          ? _value.birthDate
          // ignore: cast_nullable_to_non_nullable
          : birthDate as String?,
      currency: currency == const $CopyWithPlaceholder()
          ? _value.currency
          // ignore: cast_nullable_to_non_nullable
          : currency as String,
      locale: locale == const $CopyWithPlaceholder()
          ? _value.locale
          // ignore: cast_nullable_to_non_nullable
          : locale as Locale,
      updatedAt: updatedAt == const $CopyWithPlaceholder()
          ? _value.updatedAt
          // ignore: cast_nullable_to_non_nullable
          : updatedAt as DateTime,
    );
  }
}

extension $ProfileCopyWith on Profile {
  /// Returns a callable class that can be used as follows: `instanceOfProfile.copyWith(...)` or like so:`instanceOfProfile.copyWith.fieldName(...)`.
  // ignore: library_private_types_in_public_api
  _$ProfileCWProxy get copyWith => _$ProfileCWProxyImpl(this);
}

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Profile _$ProfileFromJson(
  Map<String, dynamic> json,
) => $checkedCreate('Profile', json, ($checkedConvert) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'kind',
      'displayName',
      'avatar',
      'birthDate',
      'currency',
      'locale',
      'updatedAt',
    ],
  );
  final val = Profile(
    id: $checkedConvert('id', (v) => v as String),
    kind: $checkedConvert(
      'kind',
      (v) => $enumDecode(_$ProfileKindEnumEnumMap, v),
    ),
    displayName: $checkedConvert('displayName', (v) => v as String),
    avatar: $checkedConvert('avatar', (v) => v as String?),
    birthDate: $checkedConvert('birthDate', (v) => v as String?),
    currency: $checkedConvert('currency', (v) => v as String),
    locale: $checkedConvert('locale', (v) => $enumDecode(_$LocaleEnumMap, v)),
    updatedAt: $checkedConvert('updatedAt', (v) => DateTime.parse(v as String)),
  );
  return val;
});

Map<String, dynamic> _$ProfileToJson(Profile instance) => <String, dynamic>{
  'id': instance.id,
  'kind': _$ProfileKindEnumEnumMap[instance.kind]!,
  'displayName': instance.displayName,
  'avatar': instance.avatar,
  'birthDate': instance.birthDate,
  'currency': instance.currency,
  'locale': _$LocaleEnumMap[instance.locale]!,
  'updatedAt': instance.updatedAt.toIso8601String(),
};

const _$ProfileKindEnumEnumMap = {
  ProfileKindEnum.user: 'user',
  ProfileKindEnum.managed: 'managed',
};

const _$LocaleEnumMap = {Locale.en: 'en', Locale.ur: 'ur'};
