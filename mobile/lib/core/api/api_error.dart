import 'package:dio/dio.dart';

/// The stable `error.code` from an API error body (`{ error: { code, message } }`), if any.
String? apiErrorCode(DioException e) {
  final data = e.response?.data;
  if (data is Map && data['error'] is Map) {
    final code = (data['error'] as Map)['code'];
    if (code is String) return code;
  }
  return null;
}

/// True when the request never got an HTTP answer (offline, server down, timeout).
bool isNetworkError(DioException e) => switch (e.type) {
  DioExceptionType.connectionError ||
  DioExceptionType.connectionTimeout ||
  DioExceptionType.sendTimeout ||
  DioExceptionType.receiveTimeout => true,
  DioExceptionType.unknown => e.response == null,
  _ => false,
};
