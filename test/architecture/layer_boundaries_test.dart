import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'layer_boundary_scan.dart';

void main() {
  test('nested feature and Core layers have exact shrink-only debt', () {
    final sources = readLayerSources();
    expect(sources, isNotEmpty);
    final baseline = (jsonDecode(
      File('test/architecture/layer_boundaries_baseline.json').readAsStringSync(),
    ) as Map<String, dynamic>).cast<String, int>();
    expect(baseline.values.every((count) => count > 0), isTrue);
    expect(
      compareLayerBaseline(baseline, layerViolations(sources)),
      isEmpty,
      reason: 'Repair new dependency violations; remove retired debts.',
    );
  });
}
