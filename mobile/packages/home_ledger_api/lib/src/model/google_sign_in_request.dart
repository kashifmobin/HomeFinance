//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:home_ledger_api/src/model/locale.dart';
import 'package:home_ledger_api/src/model/device.dart';
import 'package:copy_with_extension/copy_with_extension.dart';
import 'package:json_annotation/json_annotation.dart';

part 'google_sign_in_request.g.dart';

@CopyWith()
@JsonSerializable(
  checked: true,
  createToJson: true,
  disallowUnrecognizedKeys: false,
  explicitToJson: true,
)
class GoogleSignInRequest {
  /// Returns a new [GoogleSignInRequest] instance.
  GoogleSignInRequest({
    required this.idToken,

    required this.device,

    this.locale,
  });

  @JsonKey(name: r'idToken', required: true, includeIfNull: false)
  final String idToken;

  @JsonKey(name: r'device', required: true, includeIfNull: false)
  final Device device;

  @JsonKey(name: r'locale', required: false, includeIfNull: false)
  final Locale? locale;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GoogleSignInRequest &&
          other.idToken == idToken &&
          other.device == device &&
          other.locale == locale;

  @override
  int get hashCode => idToken.hashCode + device.hashCode + locale.hashCode;

  factory GoogleSignInRequest.fromJson(Map<String, dynamic> json) =>
      _$GoogleSignInRequestFromJson(json);

  Map<String, dynamic> toJson() => _$GoogleSignInRequestToJson(this);

  @override
  String toString() {
    return toJson().toString();
  }
}
