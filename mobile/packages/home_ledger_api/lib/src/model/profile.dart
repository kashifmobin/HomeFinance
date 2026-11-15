//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:home_ledger_api/src/model/locale.dart';
import 'package:copy_with_extension/copy_with_extension.dart';
import 'package:json_annotation/json_annotation.dart';

part 'profile.g.dart';

@CopyWith()
@JsonSerializable(
  checked: true,
  createToJson: true,
  disallowUnrecognizedKeys: false,
  explicitToJson: true,
)
class Profile {
  /// Returns a new [Profile] instance.
  Profile({
    required this.id,

    required this.kind,

    required this.displayName,

    required this.avatar,

    required this.birthDate,

    required this.currency,

    required this.locale,

    required this.updatedAt,
  });

  @JsonKey(name: r'id', required: true, includeIfNull: false)
  final String id;

  @JsonKey(name: r'kind', required: true, includeIfNull: false)
  final ProfileKindEnum kind;

  @JsonKey(name: r'displayName', required: true, includeIfNull: false)
  final String displayName;

  @JsonKey(name: r'avatar', required: true, includeIfNull: true)
  final String? avatar;

  @JsonKey(name: r'birthDate', required: true, includeIfNull: true)
  final String? birthDate;

  @JsonKey(name: r'currency', required: true, includeIfNull: false)
  final String currency;

  @JsonKey(name: r'locale', required: true, includeIfNull: false)
  final Locale locale;

  @JsonKey(name: r'updatedAt', required: true, includeIfNull: false)
  final DateTime updatedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Profile &&
          other.id == id &&
          other.kind == kind &&
          other.displayName == displayName &&
          other.avatar == avatar &&
          other.birthDate == birthDate &&
          other.currency == currency &&
          other.locale == locale &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      id.hashCode +
      kind.hashCode +
      displayName.hashCode +
      (avatar == null ? 0 : avatar.hashCode) +
      (birthDate == null ? 0 : birthDate.hashCode) +
      currency.hashCode +
      locale.hashCode +
      updatedAt.hashCode;

  factory Profile.fromJson(Map<String, dynamic> json) =>
      _$ProfileFromJson(json);

  Map<String, dynamic> toJson() => _$ProfileToJson(this);

  @override
  String toString() {
    return toJson().toString();
  }
}

enum ProfileKindEnum {
  @JsonValue(r'user')
  user(r'user'),
  @JsonValue(r'managed')
  managed(r'managed');

  const ProfileKindEnum(this.value);

  final String value;

  @override
  String toString() => value;
}
