// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'accepted.dart';

// **************************************************************************
// CopyWithGenerator
// **************************************************************************

abstract class _$AcceptedCWProxy {
  Accepted status(AcceptedStatusEnum status);

  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `Accepted(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// Accepted(...).copyWith(id: 12, name: "My name")
  /// ````
  Accepted call({AcceptedStatusEnum status});
}

/// Proxy class for `copyWith` functionality. This is a callable class and can be used as follows: `instanceOfAccepted.copyWith(...)`. Additionally contains functions for specific fields e.g. `instanceOfAccepted.copyWith.fieldName(...)`
class _$AcceptedCWProxyImpl implements _$AcceptedCWProxy {
  const _$AcceptedCWProxyImpl(this._value);

  final Accepted _value;

  @override
  Accepted status(AcceptedStatusEnum status) => this(status: status);

  @override
  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `Accepted(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// Accepted(...).copyWith(id: 12, name: "My name")
  /// ````
  Accepted call({Object? status = const $CopyWithPlaceholder()}) {
    return Accepted(
      status: status == const $CopyWithPlaceholder()
          ? _value.status
          // ignore: cast_nullable_to_non_nullable
          : status as AcceptedStatusEnum,
    );
  }
}

extension $AcceptedCopyWith on Accepted {
  /// Returns a callable class that can be used as follows: `instanceOfAccepted.copyWith(...)` or like so:`instanceOfAccepted.copyWith.fieldName(...)`.
  // ignore: library_private_types_in_public_api
  _$AcceptedCWProxy get copyWith => _$AcceptedCWProxyImpl(this);
}

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Accepted _$AcceptedFromJson(Map<String, dynamic> json) =>
    $checkedCreate('Accepted', json, ($checkedConvert) {
      $checkKeys(json, requiredKeys: const ['status']);
      final val = Accepted(
        status: $checkedConvert(
          'status',
          (v) => $enumDecode(_$AcceptedStatusEnumEnumMap, v),
        ),
      );
      return val;
    });

Map<String, dynamic> _$AcceptedToJson(Accepted instance) => <String, dynamic>{
  'status': _$AcceptedStatusEnumEnumMap[instance.status]!,
};

const _$AcceptedStatusEnumEnumMap = {AcceptedStatusEnum.accepted: 'accepted'};
