import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards design rules from CLAUDE.md that are easy to break by accident.
void main() {
  test('no piggy-bank imagery or wording: kids\' savings are a gullak (CLAUDE.md "Design")', () {
    final offenders = <String>[];
    final banned = RegExp(r'Icons\.savings|piggy', caseSensitive: false);
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File) continue;
      if (!(entity.path.endsWith('.dart') || entity.path.endsWith('.arb'))) continue;
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (banned.hasMatch(lines[i])) offenders.add('${entity.path}:${i + 1}');
      }
    }
    expect(offenders, isEmpty);
  });
}
