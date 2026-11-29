//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:copy_with_extension/copy_with_extension.dart';
import 'package:json_annotation/json_annotation.dart';

part 'device.g.dart';

@CopyWith()
@JsonSerializable(
  checked: true,
  createToJson: true,
  disallowUnrecognizedKeys: false,
  explicitToJson: true,
)
class Device {
  /// Returns a new [Device] instance.
  Device({
    required this.deviceId,

    required this.platform,

    required this.appVersion,
  });

  /// Generated once by the app and kept for the install
  @JsonKey(name: r'deviceId', required: true, includeIfNull: false)
  final String deviceId;

  @JsonKey(name: r'platform', required: true, includeIfNull: false)
  final DevicePlatformEnum platform;

  @JsonKey(name: r'appVersion', required: true, includeIfNull: false)
  final String appVersion;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Device &&
          other.deviceId == deviceId &&
          other.platform == platform &&
          other.appVersion == appVersion;

  @override
  int get hashCode =>
      deviceId.hashCode + platform.hashCode + appVersion.hashCode;

  factory Device.fromJson(Map<String, dynamic> json) => _$DeviceFromJson(json);

  Map<String, dynamic> toJson() => _$DeviceToJson(this);

  @override
  String toString() {
    return toJson().toString();
  }
}

enum DevicePlatformEnum {
  @JsonValue(r'android')
  android(r'android'),
  @JsonValue(r'ios')
  ios(r'ios');

  const DevicePlatformEnum(this.value);

  final String value;

  @override
  String toString() => value;
}
