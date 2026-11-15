//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:copy_with_extension/copy_with_extension.dart';
import 'package:json_annotation/json_annotation.dart';

part 'accepted.g.dart';

@CopyWith()
@JsonSerializable(
  checked: true,
  createToJson: true,
  disallowUnrecognizedKeys: false,
  explicitToJson: true,
)
class Accepted {
  /// Returns a new [Accepted] instance.
  Accepted({required this.status});

  @JsonKey(name: r'status', required: true, includeIfNull: false)
  final AcceptedStatusEnum status;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Accepted && other.status == status;

  @override
  int get hashCode => status.hashCode;

  factory Accepted.fromJson(Map<String, dynamic> json) =>
      _$AcceptedFromJson(json);

  Map<String, dynamic> toJson() => _$AcceptedToJson(this);

  @override
  String toString() {
    return toJson().toString();
  }
}

enum AcceptedStatusEnum {
  @JsonValue(r'accepted')
  accepted(r'accepted');

  const AcceptedStatusEnum(this.value);

  final String value;

  @override
  String toString() => value;
}
