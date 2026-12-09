import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/matrix_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_models.dart';

import '../../../../helpers/test_key.dart';

void main() {
  const rows = [
    MatrixAxisItem(id: 'r1', label: 'Red'),
    MatrixAxisItem(id: 'r2', label: 'Blue'),
  ];
  const columns = [
    MatrixAxisItem(id: 's', label: 'S'),
    MatrixAxisItem(id: 'm', label: 'M'),
    MatrixAxisItem(id: 'l', label: 'L'),
  ];
  const r1s = MatrixCellKey('r1', 's');
  const r1m = MatrixCellKey('r1', 'm');
  const r2s = MatrixCellKey('r2', 's');
  const r2m = MatrixCellKey('r2', 'm');
  const r2l = MatrixCellKey('r2', 'l');

  const price = MatrixLayer(
    id: 'price',
    labelKey: TestKey('Price'),
    kind: MatrixValueKind.money,
  );
  const qty = MatrixLayer(
    id: 'qty',
    labelKey: TestKey('Qty'),
    kind: MatrixValueKind.integer,
  );
  const barcode = MatrixLayer(
    id: 'barcode',
    labelKey: TestKey('Barcode'),
    kind: MatrixValueKind.digits,
    unique: true,
    autoOnSave: true,
  );
  final generated = MatrixLayer(
    id: 'generated',
    labelKey: const TestKey('Generated'),
    kind: MatrixValueKind.digits,
    unique: true,
    generator: (key, ordinal) => '200$ordinal',
  );
  const factory = MatrixLayer(
    id: 'factory',
    labelKey: TestKey('Factory'),
    kind: MatrixValueKind.digits,
    unique: true,
    scannable: true,
  );

  MatrixController build({Map<MatrixCellKey, MatrixCellState>? states}) =>
      MatrixController(
        rows: rows,
        columns: columns,
        layers: [price, qty, barcode, generated, factory],
        initialStates: states,
      );

  group('single cell', () {
    test('stores a trimmed value and clears it when emptied', () {
      final c = build();
      expect(c.setCell('price', r1s, ' 12 '), isTrue);
      expect(c.valueOf('price', r1s).text, '12');
      expect(c.valueOf('price', r1s).source, MatrixSource.manual);
      expect(c.setCell('price', r1s, ''), isTrue);
      expect(c.valueOf('price', r1s).isFilled, isFalse);
      expect(c.setCell('price', r1s, ''), isFalse);
    });

    test('reports a wrong kind as an error', () {
      final c = build()..setCell('price', r1s, 'abc');
      expect(c.errorFor('price', r1s), MatrixKeys.errorNumber);
      c.setCell('qty', r1s, '1.5');
      expect(c.errorFor('qty', r1s), MatrixKeys.errorInteger);
      expect(c.invalidCount('price'), 1);
    });
  });

  group('bulk apply', () {
    test('set value fills everything, then respects "empty only"', () {
      final c = build();
      final first = c.apply(
        'price',
        const MatrixScope.all(),
        MatrixOperation.setValue,
        input: '10',
      );
      expect(first.status, MatrixApplyStatus.applied);
      expect(first.changed, 6);
      final again = c.apply(
        'price',
        const MatrixScope.all(),
        MatrixOperation.setValue,
        input: '20',
      );
      expect(again.status, MatrixApplyStatus.nothingMatched);
      final replace = c.apply(
        'price',
        const MatrixScope.all(),
        MatrixOperation.setValue,
        input: '20',
        overwrite: MatrixOverwrite.all,
      );
      expect(replace.changed, 6);
      expect(c.valueOf('price', r1s).source, MatrixSource.bulk);
    });

    test('keep manual edits skips hand-typed cells', () {
      final c = build()..setCell('price', r1s, '5');
      final result = c.apply(
        'price',
        const MatrixScope.all(),
        MatrixOperation.setValue,
        input: '9',
        overwrite: MatrixOverwrite.skipManual,
      );
      expect(result.changed, 5);
      expect(c.valueOf('price', r1s).text, '5');
      expect(c.valueOf('price', r1m).text, '9');
    });

    test('row and column scopes touch only their line', () {
      final c = build();
      final row = c.apply(
        'qty',
        const MatrixScope.row('r2'),
        MatrixOperation.setValue,
        input: '3',
      );
      expect(row.changed, 3);
      expect(c.valueOf('qty', r1s).isFilled, isFalse);
      final column = c.apply(
        'qty',
        const MatrixScope.column('m'),
        MatrixOperation.setValue,
        input: '7',
        overwrite: MatrixOverwrite.all,
      );
      expect(column.changed, 2);
      expect(c.valueOf('qty', r1m).text, '7');
      expect(c.valueOf('qty', r2m).text, '7');
      expect(c.valueOf('qty', r2s).text, '3');
    });

    test('rejects a bad value', () {
      final c = build();
      final result = c.apply(
        'price',
        const MatrixScope.all(),
        MatrixOperation.setValue,
        input: 'x',
      );
      expect(result.status, MatrixApplyStatus.invalidInput);
      expect(c.canUndo, isFalse);
    });

    test('add and percent use exact decimals and never go below zero', () {
      final c = build()
        ..setCell('price', r1s, '10.00')
        ..setCell('price', r1m, '100');
      c.apply(
        'price',
        const MatrixScope.all(),
        MatrixOperation.add,
        input: '2.5',
      );
      expect(c.valueOf('price', r1s).text, '12.50');
      expect(c.valueOf('price', r1m).text, '102.50');
      c.apply(
        'price',
        const MatrixScope.all(),
        MatrixOperation.percent,
        input: '-20',
      );
      expect(c.valueOf('price', r1s).text, '10.00');
      expect(c.valueOf('price', r1m).text, '82.00');
      c.apply(
        'price',
        const MatrixScope.all(),
        MatrixOperation.add,
        input: '-1000',
      );
      expect(c.valueOf('price', r1s).text, '0.00');
      expect(c.valueOf('price', r2s).isFilled, isFalse);
    });

    test('add works on whole numbers', () {
      final c = build()..setCell('qty', r1s, '5');
      c.apply(
        'qty',
        const MatrixScope.all(),
        MatrixOperation.add,
        input: '3',
      );
      expect(c.valueOf('qty', r1s).text, '8');
    });

    test('a unique layer refuses one value for many cells', () {
      final c = build();
      final many = c.apply(
        'factory',
        const MatrixScope.all(),
        MatrixOperation.setValue,
        input: '123',
      );
      expect(many.status, MatrixApplyStatus.uniqueNeedsDistinct);
      c.selectScope(const MatrixScope.column('l'));
      c.toggleSelected(r2l);
      final one = c.apply(
        'factory',
        const MatrixScope.selection(),
        MatrixOperation.setValue,
        input: '123',
      );
      expect(one.status, MatrixApplyStatus.applied);
      expect(one.changed, 1);
    });
  });

  group('generate', () {
    test('uses stable ordinals and marks cells as auto', () {
      final c = build();
      c.apply(
        'generated',
        const MatrixScope.all(),
        MatrixOperation.generate,
      );
      expect(c.valueOf('generated', r1s).text, '2000');
      expect(c.valueOf('generated', r2s).text, '2003');
      expect(c.valueOf('generated', r1s).source, MatrixSource.auto);
      expect(c.invalidCount('generated'), 0);
    });

    test('without a generator the cells wait for the backend', () {
      final c = build();
      c.apply('barcode', const MatrixScope.all(), MatrixOperation.generate);
      expect(c.valueOf('barcode', r1s).isPendingAuto, isTrue);
      expect(c.completion('barcode'), (filled: 6, total: 6));
    });

    test('a layer that cannot generate is refused', () {
      final c = build();
      final result = c.apply(
        'price',
        const MatrixScope.all(),
        MatrixOperation.generate,
      );
      expect(result.status, MatrixApplyStatus.invalidInput);
    });
  });

  group('uniqueness', () {
    test('flags duplicates inside the table', () {
      final c = build()
        ..setCell('factory', r1s, '111')
        ..setCell('factory', r1m, '111');
      expect(c.errorFor('factory', r1s), MatrixKeys.errorDuplicate);
      expect(c.errorFor('factory', r1m), MatrixKeys.errorDuplicate);
      c.setCell('factory', r1m, '222');
      expect(c.errorFor('factory', r1s), isNull);
    });

    test('flags values used elsewhere', () {
      final c = build()
        ..setCell('factory', r1s, '999')
        ..setExternalConflicts('factory', {'999'});
      expect(c.errorFor('factory', r1s), MatrixKeys.errorTaken);
    });
  });

  group('cell states', () {
    test('disabling clears values and skips the cell afterwards', () {
      final c = build()..setCell('price', r1s, '5');
      expect(c.setDisabled([r1s], disabled: true), 1);
      expect(c.valueOf('price', r1s).isFilled, isFalse);
      expect(c.activeKeys.length, 5);
      expect(c.setCell('price', r1s, '9'), isFalse);
      expect(c.setDisabled([r1s], disabled: false), 1);
      expect(c.activeKeys.length, 6);
    });

    test('a locked cell can never be disabled', () {
      final c = build(states: {r1s: MatrixCellState.locked});
      expect(c.setDisabled([r1s], disabled: true), 0);
      expect(c.isActive(r1s), isTrue);
    });

    test('locking a saved cell clears pre-save undo history', () {
      final c = build()..setCell('price', r1s, '5');
      expect(c.canUndo, isTrue);
      expect(c.setLocked(r1s, locked: true), isTrue);
      expect(c.canUndo, isFalse);
      expect(c.setDisabled([r1s], disabled: true), 0);
      expect(c.setLocked(r1s, locked: false), isTrue);
    });
  });

  group('undo and redo', () {
    test('each operation is one step', () {
      final c = build();
      c.apply(
        'price',
        const MatrixScope.all(),
        MatrixOperation.setValue,
        input: '10',
      );
      expect(c.canUndo, isTrue);
      c.undo();
      expect(c.valueOf('price', r1s).isFilled, isFalse);
      expect(c.canRedo, isTrue);
      c.redo();
      expect(c.valueOf('price', r1s).text, '10');
      c.setCell('price', r1s, '11');
      expect(c.canRedo, isFalse);
    });

    test('restores disabled cells too', () {
      final c = build()..setDisabled([r1s], disabled: true);
      c.undo();
      expect(c.isActive(r1s), isTrue);
    });
  });

  group('scan mode', () {
    test('moves cell to cell and refuses duplicates', () {
      final c = build();
      expect(c.startScan('price'), isFalse);
      expect(c.startScan('factory'), isTrue);
      expect(c.scanCursor, r1s);
      expect(c.submitScan('111'), MatrixScanStatus.accepted);
      expect(c.scanCursor, r1m);
      expect(c.submitScan('111'), MatrixScanStatus.duplicate);
      expect(c.scanCursor, r1m);
      expect(c.submitScan('abc'), MatrixScanStatus.invalid);
      expect(c.valueOf('factory', r1s).text, '111');
    });

    test('finishes after the last active cell', () {
      final c = build();
      c.startScan('factory');
      var status = MatrixScanStatus.accepted;
      for (var i = 0; i < 6; i++) {
        status = c.submitScan('10$i');
      }
      expect(status, MatrixScanStatus.finished);
      expect(c.isScanning, isFalse);
    });
  });

  group('paste', () {
    test('fills a block from the start cell', () {
      final c = build();
      final result = c.pasteGrid('price', r1s, '1\t2\n3\t4\n');
      expect(result.changed, 4);
      expect(c.valueOf('price', r2m).text, '4');
    });

    test('skips what falls outside or is invalid', () {
      final c = build();
      final result = c.pasteGrid('price', r2m, '1\t2\tx');
      expect(result.changed, 2);
      expect(result.skipped, 1);
      expect(c.valueOf('price', r2l).text, '2');
    });
  });

  group('selection', () {
    test('selecting a line twice clears it', () {
      final c = build()..selectScope(const MatrixScope.row('r1'));
      expect(c.selection.length, 3);
      expect(c.selectionMode, isTrue);
      c.selectScope(const MatrixScope.row('r1'));
      expect(c.selection, isEmpty);
    });

    test('leaving selection mode clears the selection', () {
      final c = build()
        ..selectionMode = true
        ..toggleSelected(r1s);
      expect(c.isSelected(r1s), isTrue);
      c.selectionMode = false;
      expect(c.selection, isEmpty);
    });
  });
}
