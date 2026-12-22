import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

Iterable<File> dartFiles(String path) => Directory(path)
    .listSync(recursive: true)
    .whereType<File>()
    .where((file) => file.path.endsWith('.dart'));

void main() {
  test('cost endpoints are owned only by features/costs', () {
    final costEndpoint = RegExp(
      r'/rest/v1/(?:rpc/[^\s\x27\x22]*cost[^\s\x27\x22]*|variant_costs|variant_market_costs|cost_adjustments)',
    );
    final violations = dartFiles('lib/app')
        .where(
          (file) => !file.path
              .replaceAll(r'\', '/')
              .startsWith('lib/app/features/costs/'),
        )
        .where((file) => costEndpoint.hasMatch(file.readAsStringSync()))
        .map((file) => file.path)
        .toList();
    expect(violations, isEmpty);
  });

  test('product detail overlays are routed through Core', () {
    final violations = dartFiles('lib/app/features/catalog/products/details')
        .where(
          (file) => RegExp(
            r'\b(?:OverlayPortal|showModalBottomSheet)\b',
          ).hasMatch(file.readAsStringSync()),
        )
        .map((file) => file.path)
        .toList();
    expect(violations, isEmpty);
  });

  test('AppChipSelect is not used in feature filter surfaces', () {
    final violations = <String>[];
    for (final file in dartFiles('lib/app/features')) {
      final source = file.readAsStringSync();
      if (!source.contains('AppChipSelect<')) continue;
      // ChipSelect is still valid for editor choices and view mode. Filter
      // owners and the known inline overview filter section are not choices.
      final name = file.uri.pathSegments.last;
      if (RegExp(r'(?:filter|toolbar)', caseSensitive: false).hasMatch(name) ||
          RegExp(
            r'filterControls\s*:[\s\S]{0,200}AppChipSelect<',
          ).hasMatch(source) ||
          RegExp(
            r'if\s*\(widget\.showLocalFilters\)\s*\.\.\.\[[\s\S]{0,700}AppChipSelect<',
          ).hasMatch(source)) {
        violations.add(file.path);
      }
    }
    expect(violations, isEmpty);
  });
}
