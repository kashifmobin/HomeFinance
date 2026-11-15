// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'me_patch.dart';

// **************************************************************************
// CopyWithGenerator
// **************************************************************************

abstract class _$MePatchCWProxy {
  MePatch displayName(String? displayName);

  MePatch avatar(String? avatar);

  MePatch birthDate(String? birthDate);

  MePatch currency(String? currency);

  MePatch locale(Locale? locale);

  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `MePatch(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// MePatch(...).copyWith(id: 12, name: "My name")
  /// ````
  MePatch call({
    String? displayName,
    String? avatar,
    String? birthDate,
    String? currency,
    Locale? locale,
  });
}

/// Proxy class for `copyWith` functionality. This is a callable class and can be used as follows: `instanceOfMePatch.copyWith(...)`. Additionally contains functions for specific fields e.g. `instanceOfMePatch.copyWith.fieldName(...)`
class _$MePatchCWProxyImpl implements _$MePatchCWProxy {
  const _$MePatchCWProxyImpl(this._value);

  final MePatch _value;

  @override
  MePatch displayName(String? displayName) => this(displayName: displayName);

  @override
  MePatch avatar(String? avatar) => this(avatar: avatar);

  @override
  MePatch birthDate(String? birthDate) => this(birthDate: birthDate);

  @override
  MePatch currency(String? currency) => this(currency: currency);

  @override
  MePatch locale(Locale? locale) => this(locale: locale);

  @override
  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `MePatch(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// MePatch(...).copyWith(id: 12, name: "My name")
  /// ````
  MePatch call({
    Object? displayName = const $CopyWithPlaceholder(),
    Object? avatar = const $CopyWithPlaceholder(),
    Object? birthDate = const $CopyWithPlaceholder(),
    Object? currency = const $CopyWithPlaceholder(),
    Object? locale = const $CopyWithPlaceholder(),
  }) {
    return MePatch(
      displayName: displayName == const $CopyWithPlaceholder()
          ? _value.displayName
          // ignore: cast_nullable_to_non_nullable
          : displayName as String?,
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
          : currency as String?,
      locale: locale == const $CopyWithPlaceholder()
          ? _value.locale
          // ignore: cast_nullable_to_non_nullable
          : locale as Locale?,
    );
  }
}

extension $MePatchCopyWith on MePatch {
  /// Returns a callable class that can be used as follows: `instanceOfMePatch.copyWith(...)` or like so:`instanceOfMePatch.copyWith.fieldName(...)`.
  // ignore: library_private_types_in_public_api
  _$MePatchCWProxy get copyWith => _$MePatchCWProxyImpl(this);
}

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MePatch _$MePatchFromJson(Map<String, dynamic> json) =>
    $checkedCreate('MePatch', json, ($checkedConvert) {
      final val = MePatch(
        displayName: $checkedConvert('displayName', (v) => v as String?),
        avatar: $checkedConvert('avatar', (v) => v as String?),
        birthDate: $checkedConvert('birthDate', (v) => v as String?),
        currency: $checkedConvert('currency', (v) => v as String?),
        locale: $checkedConvert(
          'locale',
          (v) => $enumDecodeNullable(_$LocaleEnumMap, v),
        ),
      );
      return val;
    });

Map<String, dynamic> _$MePatchToJson(MePatch instance) => <String, dynamic>{
  'displayName': ?instance.displayName,
  'avatar': ?instance.avatar,
  'birthDate': ?instance.birthDate,
  'currency': ?instance.currency,
  'locale': ?_$LocaleEnumMap[instance.locale],
};

const _$LocaleEnumMap = {Locale.en: 'en', Locale.ur: 'ur'};
