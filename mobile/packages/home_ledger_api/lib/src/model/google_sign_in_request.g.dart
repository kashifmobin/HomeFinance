// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'google_sign_in_request.dart';

// **************************************************************************
// CopyWithGenerator
// **************************************************************************

abstract class _$GoogleSignInRequestCWProxy {
  GoogleSignInRequest idToken(String idToken);

  GoogleSignInRequest device(Device device);

  GoogleSignInRequest locale(Locale? locale);

  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `GoogleSignInRequest(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// GoogleSignInRequest(...).copyWith(id: 12, name: "My name")
  /// ````
  GoogleSignInRequest call({String idToken, Device device, Locale? locale});
}

/// Proxy class for `copyWith` functionality. This is a callable class and can be used as follows: `instanceOfGoogleSignInRequest.copyWith(...)`. Additionally contains functions for specific fields e.g. `instanceOfGoogleSignInRequest.copyWith.fieldName(...)`
class _$GoogleSignInRequestCWProxyImpl implements _$GoogleSignInRequestCWProxy {
  const _$GoogleSignInRequestCWProxyImpl(this._value);

  final GoogleSignInRequest _value;

  @override
  GoogleSignInRequest idToken(String idToken) => this(idToken: idToken);

  @override
  GoogleSignInRequest device(Device device) => this(device: device);

  @override
  GoogleSignInRequest locale(Locale? locale) => this(locale: locale);

  @override
  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `GoogleSignInRequest(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// GoogleSignInRequest(...).copyWith(id: 12, name: "My name")
  /// ````
  GoogleSignInRequest call({
    Object? idToken = const $CopyWithPlaceholder(),
    Object? device = const $CopyWithPlaceholder(),
    Object? locale = const $CopyWithPlaceholder(),
  }) {
    return GoogleSignInRequest(
      idToken: idToken == const $CopyWithPlaceholder()
          ? _value.idToken
          // ignore: cast_nullable_to_non_nullable
          : idToken as String,
      device: device == const $CopyWithPlaceholder()
          ? _value.device
          // ignore: cast_nullable_to_non_nullable
          : device as Device,
      locale: locale == const $CopyWithPlaceholder()
          ? _value.locale
          // ignore: cast_nullable_to_non_nullable
          : locale as Locale?,
    );
  }
}

extension $GoogleSignInRequestCopyWith on GoogleSignInRequest {
  /// Returns a callable class that can be used as follows: `instanceOfGoogleSignInRequest.copyWith(...)` or like so:`instanceOfGoogleSignInRequest.copyWith.fieldName(...)`.
  // ignore: library_private_types_in_public_api
  _$GoogleSignInRequestCWProxy get copyWith =>
      _$GoogleSignInRequestCWProxyImpl(this);
}

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

GoogleSignInRequest _$GoogleSignInRequestFromJson(Map<String, dynamic> json) =>
    $checkedCreate('GoogleSignInRequest', json, ($checkedConvert) {
      $checkKeys(json, requiredKeys: const ['idToken', 'device']);
      final val = GoogleSignInRequest(
        idToken: $checkedConvert('idToken', (v) => v as String),
        device: $checkedConvert(
          'device',
          (v) => Device.fromJson(v as Map<String, dynamic>),
        ),
        locale: $checkedConvert(
          'locale',
          (v) => $enumDecodeNullable(_$LocaleEnumMap, v),
        ),
      );
      return val;
    });

Map<String, dynamic> _$GoogleSignInRequestToJson(
  GoogleSignInRequest instance,
) => <String, dynamic>{
  'idToken': instance.idToken,
  'device': instance.device.toJson(),
  'locale': ?_$LocaleEnumMap[instance.locale],
};

const _$LocaleEnumMap = {Locale.en: 'en', Locale.ur: 'ur'};
