import 'dart:io';

import 'package:accounting_software/app/core/presentation/design_system/theme/app_text_styles.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AppFontFamily names match declared pubspec font families', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final families = RegExp(
      r'^[ \t]*-[ \t]+family:[ \t]*(\S+)',
      multiLine: true,
    ).allMatches(pubspec).map((match) => match.group(1)!).toSet();

    expect(families, containsAll([AppFontFamily.sans, AppFontFamily.mono]));
  });

  test('UI does not use unregistered IBM Plex display names', () {
    final legacy = RegExp(
      r'''fontFamily\s*:\s*['"]IBM Plex (Sans Arabic|Mono)['"]''',
    );
    final violations = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where(
          (file) =>
              file.path.endsWith('.dart') &&
              legacy.hasMatch(file.readAsStringSync()),
        )
        .map((file) => file.path);

    expect(violations, isEmpty);
  });
}
