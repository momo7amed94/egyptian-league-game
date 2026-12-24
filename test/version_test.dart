import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/fmt.dart';

void main() {
  test('the version on the settings screen is the version in pubspec', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final line = RegExp(r'^version:\s*(\S+)', multiLine: true)
        .firstMatch(pubspec)
        ?.group(1);
    expect(line, isNotNull);
    expect(appVersion, line);
  });

  test('no loose build files are left in the source tree', () {
    final strays = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => f.path)
        .where((p) => p.endsWith('.orig') || p.endsWith('.bak'))
        .toList();
    expect(strays, isEmpty, reason: 'stray build files: $strays');
  });
}
