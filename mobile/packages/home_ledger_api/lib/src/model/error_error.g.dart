// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'error_error.dart';

// **************************************************************************
// CopyWithGenerator
// **************************************************************************

abstract class _$ErrorErrorCWProxy {
  ErrorError code(String code);

  ErrorError message(String message);

  ErrorError fields(Map<String, String>? fields);

  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `ErrorError(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// ErrorError(...).copyWith(id: 12, name: "My name")
  /// ````
  ErrorError call({String code, String message, Map<String, String>? fields});
}

/// Proxy class for `copyWith` functionality. This is a callable class and can be used as follows: `instanceOfErrorError.copyWith(...)`. Additionally contains functions for specific fields e.g. `instanceOfErrorError.copyWith.fieldName(...)`
class _$ErrorErrorCWProxyImpl implements _$ErrorErrorCWProxy {
  const _$ErrorErrorCWProxyImpl(this._value);

  final ErrorError _value;

  @override
  ErrorError code(String code) => this(code: code);

  @override
  ErrorError message(String message) => this(message: message);

  @override
  ErrorError fields(Map<String, String>? fields) => this(fields: fields);

  @override
  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `ErrorError(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// ErrorError(...).copyWith(id: 12, name: "My name")
  /// ````
  ErrorError call({
    Object? code = const $CopyWithPlaceholder(),
    Object? message = const $CopyWithPlaceholder(),
    Object? fields = const $CopyWithPlaceholder(),
  }) {
    return ErrorError(
      code: code == const $CopyWithPlaceholder()
          ? _value.code
          // ignore: cast_nullable_to_non_nullable
          : code as String,
      message: message == const $CopyWithPlaceholder()
          ? _value.message
          // ignore: cast_nullable_to_non_nullable
          : message as String,
      fields: fields == const $CopyWithPlaceholder()
          ? _value.fields
          // ignore: cast_nullable_to_non_nullable
          : fields as Map<String, String>?,
    );
  }
}

extension $ErrorErrorCopyWith on ErrorError {
  /// Returns a callable class that can be used as follows: `instanceOfErrorError.copyWith(...)` or like so:`instanceOfErrorError.copyWith.fieldName(...)`.
  // ignore: library_private_types_in_public_api
  _$ErrorErrorCWProxy get copyWith => _$ErrorErrorCWProxyImpl(this);
}

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ErrorError _$ErrorErrorFromJson(Map<String, dynamic> json) =>
    $checkedCreate('ErrorError', json, ($checkedConvert) {
      $checkKeys(json, requiredKeys: const ['code', 'message']);
      final val = ErrorError(
        code: $checkedConvert('code', (v) => v as String),
        message: $checkedConvert('message', (v) => v as String),
        fields: $checkedConvert(
          'fields',
          (v) => (v as Map<String, dynamic>?)?.map(
            (k, e) => MapEntry(k, e as String),
          ),
        ),
      );
      return val;
    });

Map<String, dynamic> _$ErrorErrorToJson(ErrorError instance) =>
    <String, dynamic>{
      'code': instance.code,
      'message': instance.message,
      'fields': ?instance.fields,
    };
