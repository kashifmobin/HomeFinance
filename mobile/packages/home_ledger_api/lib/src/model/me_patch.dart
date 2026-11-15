//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:home_ledger_api/src/model/locale.dart';
import 'package:copy_with_extension/copy_with_extension.dart';
import 'package:json_annotation/json_annotation.dart';

part 'me_patch.g.dart';

@CopyWith()
@JsonSerializable(
  checked: true,
  createToJson: true,
  disallowUnrecognizedKeys: false,
  explicitToJson: true,
)
class MePatch {
  /// Returns a new [MePatch] instance.
  MePatch({
    this.displayName,

    this.avatar,

    this.birthDate,

    this.currency,

    this.locale,
  });

  @JsonKey(name: r'displayName', required: false, includeIfNull: false)
  final String? displayName;

  /// Avatar key from the app's built-in set (not an uploaded image)
  @JsonKey(name: r'avatar', required: false, includeIfNull: false)
  final String? avatar;

  @JsonKey(name: r'birthDate', required: false, includeIfNull: false)
  final String? birthDate;

  @JsonKey(name: r'currency', required: false, includeIfNull: false)
  final String? currency;

  @JsonKey(name: r'locale', required: false, includeIfNull: false)
  final Locale? locale;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MePatch &&
          other.displayName == displayName &&
          other.avatar == avatar &&
          other.birthDate == birthDate &&
          other.currency == currency &&
          other.locale == locale;

  @override
  int get hashCode =>
      displayName.hashCode +
      (avatar == null ? 0 : avatar.hashCode) +
      (birthDate == null ? 0 : birthDate.hashCode) +
      currency.hashCode +
      locale.hashCode;

  factory MePatch.fromJson(Map<String, dynamic> json) =>
      _$MePatchFromJson(json);

  Map<String, dynamic> toJson() => _$MePatchToJson(this);

  @override
  String toString() {
    return toJson().toString();
  }
}
