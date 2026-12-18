import 'package:flutter/foundation.dart';
import 'package:accounting_software/app/core/localization/keys/matrix_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_math.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_models.dart';

class _Snapshot {
  _Snapshot(this.values, this.states);

  final Map<String, Map<MatrixCellKey, MatrixCellValue>> values;
  final Map<MatrixCellKey, MatrixCellState> states;
}

/// All the logic of the matrix editor, free of widgets so it can be tested
/// and reused. Rows x columns x layers; every mutation is one undo step.
///
/// Bulk operations write values into the cells (write-through) and tag each
/// with its [MatrixSource], so "empty only" and "keep manual edits" work and
/// the result is predictable: what you see is what is saved.
class MatrixController extends ChangeNotifier {
  MatrixController({
    required this.rows,
    required this.columns,
    required this.layers,
    Map<String, Map<MatrixCellKey, MatrixCellValue>>? initialValues,
    Map<MatrixCellKey, MatrixCellState>? initialStates,
  }) : assert(layers.isNotEmpty, 'at least one layer is required'),
       _values = {
         for (final layer in layers) layer.id: {...?initialValues?[layer.id]},
       },
       _states = {...?initialStates},
       _rowIndex = {for (var i = 0; i < rows.length; i++) rows[i].id: i},
       _columnIndex = {
         for (var i = 0; i < columns.length; i++) columns[i].id: i,
       };

  static const int _historyLimit = 50;

  final List<MatrixAxisItem> rows;
  final List<MatrixAxisItem> columns;
  final List<MatrixLayer> layers;

  final Map<String, Map<MatrixCellKey, MatrixCellValue>> _values;
  final Map<MatrixCellKey, MatrixCellState> _states;
  final Map<String, int> _rowIndex;
  final Map<String, int> _columnIndex;
  final Set<MatrixCellKey> _selection = {};
  final Map<String, Set<String>> _external = {};
  final Map<String, Set<MatrixCellKey>> _duplicateCache = {};
  final List<_Snapshot> _undo = [];
  final List<_Snapshot> _redo = [];

  bool _selectionMode = false;
  String? _scanLayerId;
  MatrixCellKey? _scanCursor;

  // ─── Reading ──────────────────────────────────────────────────────────

  MatrixLayer layerOf(String layerId) =>
      layers.firstWhere((layer) => layer.id == layerId);

  MatrixCellState stateOf(MatrixCellKey key) =>
      _states[key] ?? MatrixCellState.active;

  bool isActive(MatrixCellKey key) => stateOf(key) != MatrixCellState.disabled;

  MatrixCellValue valueOf(String layerId, MatrixCellKey key) =>
      _values[layerId]?[key] ?? MatrixCellValue.empty;

  /// Read-only view of every stored value of a layer (what the caller saves).
  Map<MatrixCellKey, MatrixCellValue> valuesOf(String layerId) =>
      Map.unmodifiable(_values[layerId] ?? const {});

  /// Every active cell, row by row.
  List<MatrixCellKey> get activeKeys => [
    for (final row in rows)
      for (final column in columns)
        if (isActive(MatrixCellKey(row.id, column.id)))
          MatrixCellKey(row.id, column.id),
  ];

  int ordinalOf(MatrixCellKey key) =>
      (_rowIndex[key.rowId] ?? 0) * columns.length +
      (_columnIndex[key.columnId] ?? 0);

  ({int filled, int total}) completion(String layerId) {
    final keys = activeKeys;
    final filled = keys.where((k) => valueOf(layerId, k).isFilled).length;
    return (filled: filled, total: keys.length);
  }

  int invalidCount(String layerId) =>
      activeKeys.where((k) => errorFor(layerId, k) != null).length;

  /// Why a cell value is not acceptable, or null.
  AppKey? errorFor(String layerId, MatrixCellKey key) {
    if (!isActive(key)) return null;
    final layer = layerOf(layerId);
    final text = valueOf(layerId, key).text;
    if (text.isEmpty) return null;
    final kindError = _kindError(layer, text);
    if (kindError != null) return kindError;
    final custom = layer.validator?.call(text);
    if (custom != null) return custom;
    if (layer.unique) {
      if (_duplicates(layerId).contains(key)) return MatrixKeys.errorDuplicate;
      if (_external[layerId]?.contains(text) ?? false) {
        return MatrixKeys.errorTaken;
      }
    }
    return null;
  }

  AppKey? _kindError(MatrixLayer layer, String text) {
    switch (layer.kind) {
      case MatrixValueKind.money:
        return MatrixMath.isNonNegativeNumber(text)
            ? null
            : MatrixKeys.errorNumber;
      case MatrixValueKind.integer:
        return RegExp(r'^\d+$').hasMatch(text) ? null : MatrixKeys.errorInteger;
      case MatrixValueKind.digits:
        return RegExp(r'^\d+$').hasMatch(text) ? null : MatrixKeys.errorDigits;
      case MatrixValueKind.text:
        return null;
    }
  }

  Set<MatrixCellKey> _duplicates(String layerId) =>
      _duplicateCache.putIfAbsent(layerId, () {
        final seen = <String, MatrixCellKey>{};
        final duplicated = <MatrixCellKey>{};
        for (final key in activeKeys) {
          final text = valueOf(layerId, key).text;
          if (text.isEmpty) continue;
          final first = seen[text];
          if (first == null) {
            seen[text] = key;
          } else {
            duplicated
              ..add(first)
              ..add(key);
          }
        }
        return duplicated;
      });

  /// Values of a layer already used outside this matrix (checked by the
  /// caller against the database); matching cells get `errorTaken`.
  void setExternalConflicts(String layerId, Set<String> values) {
    _external[layerId] = values;
    notifyListeners();
  }

  // ─── Editing one cell ─────────────────────────────────────────────────

  /// Sets one cell by hand. Returns true when something changed.
  bool setCell(
    String layerId,
    MatrixCellKey key,
    String text, {
    MatrixSource source = MatrixSource.manual,
  }) {
    if (!isActive(key)) return false;
    final value = text.trim();
    final current = valueOf(layerId, key);
    final next = MatrixCellValue(value, source);
    if (current == next || (value.isEmpty && !current.isFilled)) return false;
    _record();
    _store(layerId, key, value.isEmpty ? null : next);
    _changed();
    return true;
  }

  void _store(String layerId, MatrixCellKey key, MatrixCellValue? value) {
    final layer = _values[layerId]!;
    if (value == null) {
      layer.remove(key);
    } else {
      layer[key] = value;
    }
  }

  /// Marks an active cell as a saved, read-only combination.
  bool setLocked(MatrixCellKey key, {required bool locked}) {
    final current = stateOf(key);
    if (locked && current == MatrixCellState.locked) return false;
    if (!locked && current != MatrixCellState.locked) return false;
    if (locked) {
      _states[key] = MatrixCellState.locked;
    } else {
      _states.remove(key);
    }
    // A persistence boundary must not be undone by edits made before saving.
    _undo.clear();
    _redo.clear();
    _changed();
    return true;
  }

  /// Disables or re-enables cells. Locked cells are never disabled; disabling
  /// clears the cell's values in every layer.
  int setDisabled(Iterable<MatrixCellKey> keys, {required bool disabled}) {
    final targets = [
      for (final key in keys)
        if (disabled
            ? stateOf(key) == MatrixCellState.active
            : stateOf(key) == MatrixCellState.disabled)
          key,
    ];
    if (targets.isEmpty) return 0;
    _record();
    for (final key in targets) {
      if (disabled) {
        _states[key] = MatrixCellState.disabled;
        for (final layer in layers) {
          _values[layer.id]!.remove(key);
        }
        _selection.remove(key);
      } else {
        _states.remove(key);
      }
    }
    _changed();
    return targets.length;
  }

  List<MatrixCellKey> keysFor(
    MatrixScope scope, {
    bool includeDisabled = false,
  }) {
    final base = includeDisabled
        ? [
            for (final row in rows)
              for (final column in columns) MatrixCellKey(row.id, column.id),
          ]
        : activeKeys;
    switch (scope.kind) {
      case MatrixScopeKind.all:
        return base;
      case MatrixScopeKind.row:
        return [
          for (final key in base)
            if (key.rowId == scope.id) key,
        ];
      case MatrixScopeKind.column:
        return [
          for (final key in base)
            if (key.columnId == scope.id) key,
        ];
      case MatrixScopeKind.selection:
        return [
          for (final key in base)
            if (_selection.contains(key)) key,
        ];
    }
  }

  // ─── Bulk operations ──────────────────────────────────────────────────

  /// Applies [operation] to the cells of [scope] in one undo step.
  ///
  /// `setValue` honours [overwrite]; `generate` too. `add` and `percent`
  /// transform existing numeric values only, so they ignore [overwrite].
  MatrixApplyResult apply(
    String layerId,
    MatrixScope scope,
    MatrixOperation operation, {
    String input = '',
    MatrixOverwrite overwrite = MatrixOverwrite.emptyOnly,
  }) {
    final layer = layerOf(layerId);
    final keys = keysFor(scope);
    final text = input.trim();
    final changes = <MatrixCellKey, MatrixCellValue>{};

    bool allowed(MatrixCellValue current) => switch (overwrite) {
      MatrixOverwrite.emptyOnly => !current.isFilled,
      MatrixOverwrite.skipManual =>
        !(current.isFilled && current.source == MatrixSource.manual),
      MatrixOverwrite.all => true,
    };

    switch (operation) {
      case MatrixOperation.setValue:
        if (text.isEmpty || _kindError(layer, text) != null) {
          return const MatrixApplyResult(MatrixApplyStatus.invalidInput);
        }
        final custom = layer.validator?.call(text);
        if (custom != null) {
          return const MatrixApplyResult(MatrixApplyStatus.invalidInput);
        }
        final targets = [
          for (final key in keys)
            if (allowed(valueOf(layerId, key))) key,
        ];
        if (layer.unique && targets.length > 1) {
          return const MatrixApplyResult(MatrixApplyStatus.uniqueNeedsDistinct);
        }
        for (final key in targets) {
          changes[key] = MatrixCellValue(text, MatrixSource.bulk);
        }
      case MatrixOperation.add:
      case MatrixOperation.percent:
        if (!layer.isNumeric || !MatrixMath.isNumber(text)) {
          return const MatrixApplyResult(MatrixApplyStatus.invalidInput);
        }
        final digits = layer.kind == MatrixValueKind.integer
            ? 0
            : layer.fractionDigits;
        for (final key in keys) {
          final current = valueOf(layerId, key);
          if (current.text.isEmpty) continue;
          final result = operation == MatrixOperation.add
              ? MatrixMath.add(current.text, text, digits: digits)
              : MatrixMath.percent(current.text, text, digits: digits);
          if (result != null && result != current.text) {
            changes[key] = MatrixCellValue(result, MatrixSource.bulk);
          }
        }
      case MatrixOperation.generate:
        if (!layer.canGenerate) {
          return const MatrixApplyResult(MatrixApplyStatus.invalidInput);
        }
        final generator = layer.generator;
        final taken = {
          for (final key in activeKeys)
            if (valueOf(layerId, key).text.isNotEmpty)
              valueOf(layerId, key).text,
        };
        for (final key in keys) {
          final current = valueOf(layerId, key);
          if (!allowed(current)) continue;
          if (generator == null) {
            if (current.isPendingAuto) continue;
            changes[key] = const MatrixCellValue('', MatrixSource.auto);
            continue;
          }
          final generated = generator(key, ordinalOf(key)).trim();
          if (generated.isEmpty || generated == current.text) continue;
          if (layer.unique && taken.contains(generated)) continue;
          taken.add(generated);
          changes[key] = MatrixCellValue(generated, MatrixSource.auto);
        }
    }

    if (changes.isEmpty) {
      return const MatrixApplyResult(MatrixApplyStatus.nothingMatched);
    }
    _record();
    changes.forEach((key, value) => _store(layerId, key, value));
    _changed();
    return MatrixApplyResult(MatrixApplyStatus.applied, changes.length);
  }

  /// Empties the layer's values in [scope] (one undo step).
  int clear(String layerId, MatrixScope scope) {
    final targets = [
      for (final key in keysFor(scope))
        if (valueOf(layerId, key).isFilled) key,
    ];
    if (targets.isEmpty) return 0;
    _record();
    for (final key in targets) {
      _store(layerId, key, null);
    }
    _changed();
    return targets.length;
  }

  /// Pastes spreadsheet text (tabs between columns, new lines between rows)
  /// starting at [start]. Invalid or inactive cells are skipped and counted.
  MatrixPasteResult pasteGrid(
    String layerId,
    MatrixCellKey start,
    String text,
  ) {
    final layer = layerOf(layerId);
    final lines = text.split(RegExp(r'\r?\n'));
    while (lines.isNotEmpty && lines.last.isEmpty) {
      lines.removeLast();
    }
    final startRow = _rowIndex[start.rowId] ?? 0;
    final startColumn = _columnIndex[start.columnId] ?? 0;
    final changes = <MatrixCellKey, MatrixCellValue>{};
    var skipped = 0;
    for (var r = 0; r < lines.length; r++) {
      final cells = lines[r].split('\t');
      for (var c = 0; c < cells.length; c++) {
        final row = startRow + r;
        final column = startColumn + c;
        if (row >= rows.length || column >= columns.length) {
          skipped++;
          continue;
        }
        final key = MatrixCellKey(rows[row].id, columns[column].id);
        final value = cells[c].trim();
        if (!isActive(key) ||
            value.isEmpty ||
            _kindError(layer, value) != null ||
            layer.validator?.call(value) != null) {
          skipped++;
          continue;
        }
        changes[key] = MatrixCellValue(value, MatrixSource.manual);
      }
    }
    if (changes.isNotEmpty) {
      _record();
      changes.forEach((key, value) => _store(layerId, key, value));
      _changed();
    }
    return MatrixPasteResult(changed: changes.length, skipped: skipped);
  }

  // ─── Selection ────────────────────────────────────────────────────────

  bool get selectionMode => _selectionMode;
  Set<MatrixCellKey> get selection => Set.unmodifiable(_selection);

  set selectionMode(bool value) {
    if (_selectionMode == value) return;
    _selectionMode = value;
    if (!value) _selection.clear();
    notifyListeners();
  }

  bool isSelected(MatrixCellKey key) => _selection.contains(key);

  void toggleSelected(MatrixCellKey key) {
    if (!isActive(key)) return;
    if (!_selection.remove(key)) _selection.add(key);
    notifyListeners();
  }

  /// Selects a whole row or column; selects all of it, or clears it when it
  /// is already fully selected.
  void selectScope(MatrixScope scope) {
    final keys = keysFor(scope);
    final allSelected = keys.isNotEmpty && keys.every(_selection.contains);
    if (allSelected) {
      _selection.removeAll(keys);
    } else {
      _selection.addAll(keys);
    }
    _selectionMode = true;
    notifyListeners();
  }

  void clearSelection() {
    _selection.clear();
    notifyListeners();
  }

  // ─── Scan mode ────────────────────────────────────────────────────────

  String? get scanLayerId => _scanLayerId;
  MatrixCellKey? get scanCursor => _scanCursor;
  bool get isScanning => _scanLayerId != null;

  /// Starts scanning into [layerId]; the cursor lands on the first empty
  /// active cell (or the first active cell).
  bool startScan(String layerId) {
    if (!layerOf(layerId).scannable) return false;
    final keys = activeKeys;
    if (keys.isEmpty) return false;
    _scanLayerId = layerId;
    _scanCursor = keys.firstWhere(
      (key) => !valueOf(layerId, key).isFilled,
      orElse: () => keys.first,
    );
    notifyListeners();
    return true;
  }

  void stopScan() {
    if (!isScanning) return;
    _scanLayerId = null;
    _scanCursor = null;
    notifyListeners();
  }

  /// Writes [text] into the cursor cell and moves to the next one. A scanned
  /// value that is invalid or already used is refused and the cursor stays.
  MatrixScanStatus submitScan(String text) {
    final layerId = _scanLayerId;
    final cursor = _scanCursor;
    if (layerId == null || cursor == null) return MatrixScanStatus.notScanning;
    final layer = layerOf(layerId);
    final value = text.trim();
    if (value.isEmpty ||
        _kindError(layer, value) != null ||
        layer.validator?.call(value) != null) {
      return MatrixScanStatus.invalid;
    }
    final usedElsewhere = activeKeys.any(
      (key) => key != cursor && valueOf(layerId, key).text == value,
    );
    if (layer.unique &&
        (usedElsewhere || (_external[layerId]?.contains(value) ?? false))) {
      return MatrixScanStatus.duplicate;
    }
    _record();
    _store(layerId, cursor, MatrixCellValue(value, MatrixSource.manual));
    final keys = activeKeys;
    final next = keys.indexOf(cursor) + 1;
    final finished = next >= keys.length;
    _scanCursor = finished ? null : keys[next];
    if (finished) _scanLayerId = null;
    _changed();
    return finished ? MatrixScanStatus.finished : MatrixScanStatus.accepted;
  }

  // ─── Undo / redo ──────────────────────────────────────────────────────

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  _Snapshot _capture() => _Snapshot({
    for (final entry in _values.entries) entry.key: Map.of(entry.value),
  }, Map.of(_states));

  void _restore(_Snapshot snapshot) {
    for (final entry in snapshot.values.entries) {
      _values[entry.key]!
        ..clear()
        ..addAll(entry.value);
    }
    _states
      ..clear()
      ..addAll(snapshot.states);
    _selection.removeWhere((key) => !isActive(key));
  }

  void _record() {
    _undo.add(_capture());
    if (_undo.length > _historyLimit) _undo.removeAt(0);
    _redo.clear();
  }

  void undo() {
    if (!canUndo) return;
    _redo.add(_capture());
    _restore(_undo.removeLast());
    _changed();
  }

  void redo() {
    if (!canRedo) return;
    _undo.add(_capture());
    _restore(_redo.removeLast());
    _changed();
  }

  void _changed() {
    _duplicateCache.clear();
    notifyListeners();
  }
}
