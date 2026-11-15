//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:copy_with_extension/copy_with_extension.dart';
import 'package:json_annotation/json_annotation.dart';

part 'session.g.dart';

@CopyWith()
@JsonSerializable(
  checked: true,
  createToJson: true,
  disallowUnrecognizedKeys: false,
  explicitToJson: true,
)
class Session {
  /// Returns a new [Session] instance.
  Session({
    required this.id,

    required this.deviceId,

    required this.platform,

    required this.createdAt,

    required this.lastUsedAt,

    required this.current,
  });

  @JsonKey(name: r'id', required: true, includeIfNull: false)
  final String id;

  @JsonKey(name: r'deviceId', required: true, includeIfNull: true)
  final String? deviceId;

  @JsonKey(name: r'platform', required: true, includeIfNull: true)
  final SessionPlatformEnum? platform;

  @JsonKey(name: r'createdAt', required: true, includeIfNull: false)
  final DateTime createdAt;

  @JsonKey(name: r'lastUsedAt', required: true, includeIfNull: false)
  final DateTime lastUsedAt;

  @JsonKey(name: r'current', required: true, includeIfNull: false)
  final bool current;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Session &&
          other.id == id &&
          other.deviceId == deviceId &&
          other.platform == platform &&
          other.createdAt == createdAt &&
          other.lastUsedAt == lastUsedAt &&
          other.current == current;

  @override
  int get hashCode =>
      id.hashCode +
      (deviceId == null ? 0 : deviceId.hashCode) +
      (platform == null ? 0 : platform.hashCode) +
      createdAt.hashCode +
      lastUsedAt.hashCode +
      current.hashCode;

  factory Session.fromJson(Map<String, dynamic> json) =>
      _$SessionFromJson(json);

  Map<String, dynamic> toJson() => _$SessionToJson(this);

  @override
  String toString() {
    return toJson().toString();
  }
}

enum SessionPlatformEnum {
  @JsonValue(r'android')
  android(r'android'),
  @JsonValue(r'ios')
  ios(r'ios');

  const SessionPlatformEnum(this.value);

  final String value;

  @override
  String toString() => value;
}
