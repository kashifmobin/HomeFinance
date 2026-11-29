//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:home_ledger_api/src/model/locale.dart';
import 'package:home_ledger_api/src/model/device.dart';
import 'package:copy_with_extension/copy_with_extension.dart';
import 'package:json_annotation/json_annotation.dart';

part 'otp_verify_request.g.dart';

@CopyWith()
@JsonSerializable(
  checked: true,
  createToJson: true,
  disallowUnrecognizedKeys: false,
  explicitToJson: true,
)
class OtpVerifyRequest {
  /// Returns a new [OtpVerifyRequest] instance.
  OtpVerifyRequest({
    required this.email,

    required this.code,

    required this.device,

    this.locale,
  });

  @JsonKey(name: r'email', required: true, includeIfNull: false)
  final String email;

  @JsonKey(name: r'code', required: true, includeIfNull: false)
  final String code;

  @JsonKey(name: r'device', required: true, includeIfNull: false)
  final Device device;

  @JsonKey(name: r'locale', required: false, includeIfNull: false)
  final Locale? locale;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OtpVerifyRequest &&
          other.email == email &&
          other.code == code &&
          other.device == device &&
          other.locale == locale;

  @override
  int get hashCode =>
      email.hashCode + code.hashCode + device.hashCode + locale.hashCode;

  factory OtpVerifyRequest.fromJson(Map<String, dynamic> json) =>
      _$OtpVerifyRequestFromJson(json);

  Map<String, dynamic> toJson() => _$OtpVerifyRequestToJson(this);

  @override
  String toString() {
    return toJson().toString();
  }
}
