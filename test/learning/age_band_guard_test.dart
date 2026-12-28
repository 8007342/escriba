// The learner's age decides one thing: the pacing profile. Everything else
// asks for the profile's numbers, so a children's path stays a matter of
// PacingConfig (design D11 of language-pairs-and-latin).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the age band is read only where the pacing profile is chosen', () {
    // The stored field itself.
    const allowedFiles = {'lib/storage/records.dart'};
    final uses = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final path = f.path.replaceAll(r'\', '/');
      if (!path.endsWith('.dart') || allowedFiles.contains(path)) continue;
      for (final (i, line) in f.readAsLinesSync().indexed) {
        if (line.trimLeft().startsWith('//')) continue;
        if (RegExp(r'\bageBand\b|\bisChild\b').hasMatch(line)) uses.add('$path:${i + 1}: ${line.trim()}');
      }
    }
    expect(uses, hasLength(1), reason: uses.join('\n'));
    expect(uses.single, contains('learnerProfile => switch (profile.ageBand)'));
  });
}
