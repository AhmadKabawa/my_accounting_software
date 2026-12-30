import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';

void main() {
  final start = DateTime.utc(2026);
  DateTime at(int ms) => start.add(Duration(milliseconds: ms));

  test('a code held in front of the camera counts once', () {
    final gate = ScanGate();
    expect(gate.accept('A', at(0)), isTrue);
    for (var ms = 250; ms <= 5000; ms += 250) {
      expect(gate.accept('A', at(ms)), isFalse);
    }
  });

  test('a code counts again after leaving the view', () {
    final gate = ScanGate();
    expect(gate.accept('A', at(0)), isTrue);
    expect(gate.accept('A', at(1500)), isTrue);
  });

  test('a different code counts immediately', () {
    final gate = ScanGate();
    expect(gate.accept('A', at(0)), isTrue);
    expect(gate.accept('B', at(100)), isTrue);
    expect(gate.accept('A', at(200)), isFalse);
  });
}
