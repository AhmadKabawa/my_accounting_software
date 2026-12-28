import 'dart:convert';

import 'layer_boundary_scan.dart';

/// Read-only inventory. Never writes or blesses the baseline automatically.
void main() {
  final sources = readLayerSources();
  if (sources.isEmpty) throw StateError('No Dart layer sources found');
  final found = layerViolations(sources);
  print('LAYER_BASELINE_BEGIN');
  print(const JsonEncoder.withIndent('  ').convert(found));
  print('LAYER_BASELINE_END');
}
