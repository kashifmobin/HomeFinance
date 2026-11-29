//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:home_ledger_api/src/model/session.dart';
import 'package:copy_with_extension/copy_with_extension.dart';
import 'package:json_annotation/json_annotation.dart';

part 'list_sessions200_response.g.dart';

@CopyWith()
@JsonSerializable(
  checked: true,
  createToJson: true,
  disallowUnrecognizedKeys: false,
  explicitToJson: true,
)
class ListSessions200Response {
  /// Returns a new [ListSessions200Response] instance.
  ListSessions200Response({required this.sessions});

  @JsonKey(name: r'sessions', required: true, includeIfNull: false)
  final List<Session> sessions;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ListSessions200Response && other.sessions == sessions;

  @override
  int get hashCode => sessions.hashCode;

  factory ListSessions200Response.fromJson(Map<String, dynamic> json) =>
      _$ListSessions200ResponseFromJson(json);

  Map<String, dynamic> toJson() => _$ListSessions200ResponseToJson(this);

  @override
  String toString() {
    return toJson().toString();
  }
}
