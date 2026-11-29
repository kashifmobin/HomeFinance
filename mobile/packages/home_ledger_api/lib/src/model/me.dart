//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:home_ledger_api/src/model/me_user.dart';
import 'package:home_ledger_api/src/model/profile.dart';
import 'package:copy_with_extension/copy_with_extension.dart';
import 'package:json_annotation/json_annotation.dart';

part 'me.g.dart';

@CopyWith()
@JsonSerializable(
  checked: true,
  createToJson: true,
  disallowUnrecognizedKeys: false,
  explicitToJson: true,
)
class Me {
  /// Returns a new [Me] instance.
  Me({required this.user, required this.profile});

  @JsonKey(name: r'user', required: true, includeIfNull: false)
  final MeUser user;

  @JsonKey(name: r'profile', required: true, includeIfNull: false)
  final Profile profile;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Me && other.user == user && other.profile == profile;

  @override
  int get hashCode => user.hashCode + profile.hashCode;

  factory Me.fromJson(Map<String, dynamic> json) => _$MeFromJson(json);

  Map<String, dynamic> toJson() => _$MeToJson(this);

  @override
  String toString() {
    return toJson().toString();
  }
}
