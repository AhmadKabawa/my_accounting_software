import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';

/// What a layer stores. Decides validation, the keyboard and which bulk
/// operations make sense (`add`/`percent` need a number).
enum MatrixValueKind { money, integer, digits, text }

/// Where a cell value came from. Lets bulk operations respect manual edits.
enum MatrixSource { manual, bulk, auto }

/// `disabled`: the combination is not produced (no values, skipped by every
/// operation). `locked`: an existing combination; the cell can never be
/// disabled. Its value is read-only only when its layer opts into that policy.
enum MatrixCellState { active, disabled, locked }

/// Which cells a bulk operation may overwrite.
enum MatrixOverwrite { emptyOnly, skipManual, all }

enum MatrixOperation { setValue, add, percent, generate }

enum MatrixScopeKind { all, row, column, selection }

enum MatrixApplyStatus {
  applied,
  nothingMatched,
  invalidInput,
  uniqueNeedsDistinct,
}

/// One row or column of the matrix (a color, a size...). [label] is data, so
/// it is a ready string. [data] carries the caller's own object for custom
/// header builders.
class MatrixAxisItem {
  const MatrixAxisItem({required this.id, required this.label, this.data});

  final String id;
  final String label;
  final Object? data;
}

class MatrixCellKey extends Equatable {
  const MatrixCellKey(this.rowId, this.columnId);

  final String rowId;
  final String columnId;

  @override
  List<Object?> get props => [rowId, columnId];
}

class MatrixCellValue extends Equatable {
  const MatrixCellValue(this.text, this.source);

  static const empty = MatrixCellValue('', MatrixSource.manual);

  final String text;
  final MatrixSource source;

  /// An `auto` cell with no text yet: the value is produced when saving.
  bool get isPendingAuto => source == MatrixSource.auto && text.isEmpty;

  bool get isFilled => text.isNotEmpty || isPendingAuto;

  @override
  List<Object?> get props => [text, source];
}

/// Produces a value for a cell. [ordinal] is the cell's stable position
/// (row-major), so regenerating gives the same numbers.
typedef MatrixGenerator = String Function(MatrixCellKey key, int ordinal);

/// One dimension of data stored per cell (price, quantity, barcode...).
class MatrixLayer {
  const MatrixLayer({
    required this.id,
    required this.labelKey,
    required this.kind,
    this.unique = false,
    this.generator,
    this.autoOnSave = false,
    this.scannable = false,
    this.fractionDigits = 2,
    this.validator,
    this.manualSourceLabelKey,
    this.autoSourceLabelKey,
    this.readOnlyLocked = false,
    this.readOnly = false,
  });

  final String id;
  final AppKey labelKey;
  final MatrixValueKind kind;

  /// Values must differ between cells (barcodes). Disables "same value for
  /// many cells" and flags duplicates.
  final bool unique;

  /// Local generator. When null and [autoOnSave] is true, generated cells stay
  /// empty and are marked `auto`: the backend produces the final value.
  final MatrixGenerator? generator;
  final bool autoOnSave;

  /// Enables the scan mode (cursor moves cell to cell after each scan).
  final bool scannable;

  /// Decimals kept by `add`/`percent` on money layers (currency data).
  final int fractionDigits;

  /// Extra check after the built-in kind check; return the error text key.
  final AppKey? Function(String value)? validator;

  /// Optional source labels shown as per-cell icons with tooltips.
  final AppKey? manualSourceLabelKey;
  final AppKey? autoSourceLabelKey;

  /// When true, locked cells are also read-only. Defaults to editable so
  /// barcode matrices can edit values while protecting the combination axis.
  final bool readOnlyLocked;

  /// When true, the entire layer is read-only (cells cannot be edited).
  final bool readOnly;

  bool get canGenerate => generator != null || autoOnSave;
  bool get isNumeric =>
      kind == MatrixValueKind.money || kind == MatrixValueKind.integer;
}

class MatrixScope {
  const MatrixScope.all() : kind = MatrixScopeKind.all, id = null;
  const MatrixScope.row(String this.id) : kind = MatrixScopeKind.row;
  const MatrixScope.column(String this.id) : kind = MatrixScopeKind.column;
  const MatrixScope.selection() : kind = MatrixScopeKind.selection, id = null;

  final MatrixScopeKind kind;
  final String? id;

  @override
  bool operator ==(Object other) =>
      other is MatrixScope && other.kind == kind && other.id == id;

  @override
  int get hashCode => Object.hash(kind, id);
}

class MatrixApplyResult {
  const MatrixApplyResult(this.status, [this.changed = 0]);

  final MatrixApplyStatus status;
  final int changed;
}

enum MatrixScanStatus { accepted, invalid, duplicate, finished, notScanning }

class MatrixPasteResult {
  const MatrixPasteResult({required this.changed, required this.skipped});

  final int changed;
  final int skipped;
}
