import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final readme = File('README.md').readAsStringSync();

  test('local README links resolve', () {
    for (final link in RegExp(r'\]\(([^)]+)\)').allMatches(readme)) {
      final uri = Uri.parse(link[1]!);
      if (uri.hasScheme || uri.path.isEmpty) continue;
      final path = Uri.decodeComponent(uri.path);
      expect(
        FileSystemEntity.typeSync(path),
        isNot(FileSystemEntityType.notFound),
        reason: path,
      );
    }
  });
}
