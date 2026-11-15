import 'package:home_ledger_api/src/model/accepted.dart';
import 'package:home_ledger_api/src/model/auth_response.dart';
import 'package:home_ledger_api/src/model/device.dart';
import 'package:home_ledger_api/src/model/error.dart';
import 'package:home_ledger_api/src/model/error_error.dart';
import 'package:home_ledger_api/src/model/google_sign_in_request.dart';
import 'package:home_ledger_api/src/model/health_status.dart';
import 'package:home_ledger_api/src/model/list_sessions200_response.dart';
import 'package:home_ledger_api/src/model/me.dart';
import 'package:home_ledger_api/src/model/me_patch.dart';
import 'package:home_ledger_api/src/model/me_user.dart';
import 'package:home_ledger_api/src/model/otp_request.dart';
import 'package:home_ledger_api/src/model/otp_verify_request.dart';
import 'package:home_ledger_api/src/model/profile.dart';
import 'package:home_ledger_api/src/model/refresh_request.dart';
import 'package:home_ledger_api/src/model/session.dart';
import 'package:home_ledger_api/src/model/token_pair.dart';

final _regList = RegExp(r'^List<(.*)>$');
final _regSet = RegExp(r'^Set<(.*)>$');
final _regMap = RegExp(r'^Map<String,(.*)>$');

ReturnType deserialize<ReturnType, BaseType>(
  dynamic value,
  String targetType, {
  bool growable = true,
}) {
  switch (targetType) {
    case 'String':
      return '$value' as ReturnType;
    case 'int':
      return (value is int ? value : int.parse('$value')) as ReturnType;
    case 'bool':
      if (value is bool) {
        return value as ReturnType;
      }
      final valueString = '$value'.toLowerCase();
      return (valueString == 'true' || valueString == '1') as ReturnType;
    case 'double':
      return (value is double ? value : double.parse('$value')) as ReturnType;
    case 'Accepted':
      return Accepted.fromJson(value as Map<String, dynamic>) as ReturnType;
    case 'AuthResponse':
      return AuthResponse.fromJson(value as Map<String, dynamic>) as ReturnType;
    case 'Device':
      return Device.fromJson(value as Map<String, dynamic>) as ReturnType;
    case 'Error':
      return Error.fromJson(value as Map<String, dynamic>) as ReturnType;
    case 'ErrorError':
      return ErrorError.fromJson(value as Map<String, dynamic>) as ReturnType;
    case 'GoogleSignInRequest':
      return GoogleSignInRequest.fromJson(value as Map<String, dynamic>)
          as ReturnType;
    case 'HealthStatus':
      return HealthStatus.fromJson(value as Map<String, dynamic>) as ReturnType;
    case 'ListSessions200Response':
      return ListSessions200Response.fromJson(value as Map<String, dynamic>)
          as ReturnType;
    case 'Locale':
    case 'Me':
      return Me.fromJson(value as Map<String, dynamic>) as ReturnType;
    case 'MePatch':
      return MePatch.fromJson(value as Map<String, dynamic>) as ReturnType;
    case 'MeUser':
      return MeUser.fromJson(value as Map<String, dynamic>) as ReturnType;
    case 'OtpRequest':
      return OtpRequest.fromJson(value as Map<String, dynamic>) as ReturnType;
    case 'OtpVerifyRequest':
      return OtpVerifyRequest.fromJson(value as Map<String, dynamic>)
          as ReturnType;
    case 'Profile':
      return Profile.fromJson(value as Map<String, dynamic>) as ReturnType;
    case 'RefreshRequest':
      return RefreshRequest.fromJson(value as Map<String, dynamic>)
          as ReturnType;
    case 'Session':
      return Session.fromJson(value as Map<String, dynamic>) as ReturnType;
    case 'TokenPair':
      return TokenPair.fromJson(value as Map<String, dynamic>) as ReturnType;
    default:
      RegExpMatch? match;

      if (value is List && (match = _regList.firstMatch(targetType)) != null) {
        targetType = match![1]!; // ignore: parameter_assignments
        return value
                .map<BaseType>(
                  (dynamic v) => deserialize<BaseType, BaseType>(
                    v,
                    targetType,
                    growable: growable,
                  ),
                )
                .toList(growable: growable)
            as ReturnType;
      }
      if (value is Set && (match = _regSet.firstMatch(targetType)) != null) {
        targetType = match![1]!; // ignore: parameter_assignments
        return value
                .map<BaseType>(
                  (dynamic v) => deserialize<BaseType, BaseType>(
                    v,
                    targetType,
                    growable: growable,
                  ),
                )
                .toSet()
            as ReturnType;
      }
      if (value is Map && (match = _regMap.firstMatch(targetType)) != null) {
        targetType = match![1]!.trim(); // ignore: parameter_assignments
        return Map<String, BaseType>.fromIterables(
              value.keys as Iterable<String>,
              value.values.map(
                (dynamic v) => deserialize<BaseType, BaseType>(
                  v,
                  targetType,
                  growable: growable,
                ),
              ),
            )
            as ReturnType;
      }
      break;
  }
  throw Exception('Cannot deserialize');
}
