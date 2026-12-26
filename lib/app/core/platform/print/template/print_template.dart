import 'package:equatable/equatable.dart';

import '../device/printer_role.dart';
import '../label/barcode_symbology.dart';

enum PrintTemplateKind { label, priceTag, sheet }

enum PrintTextAlignment { start, center, end }

enum PrintImageSource { asset, brandLogo }

const printBrandLogoFieldId = 'brandLogo';

enum PrintImageFit { contain, cover, fill }

final class PrintMargins extends Equatable {
  const PrintMargins({
    this.topMm = 0,
    this.rightMm = 0,
    this.bottomMm = 0,
    this.leftMm = 0,
  });

  final double topMm;
  final double rightMm;
  final double bottomMm;
  final double leftMm;

  @override
  List<Object?> get props => [topMm, rightMm, bottomMm, leftMm];
}

/// Optional grid geometry for sheet templates.
final class PrintSheetLayout extends Equatable {
  const PrintSheetLayout({
    required this.columns,
    required this.rows,
    required this.cellWidthMm,
    required this.cellHeightMm,
    this.gapXMm = 0,
    this.gapYMm = 0,
    this.paddingMm = 1,
  });

  final int columns;
  final int rows;
  final double cellWidthMm;
  final double cellHeightMm;
  final double gapXMm;
  final double gapYMm;
  final double paddingMm;

  @override
  List<Object?> get props => [
    columns,
    rows,
    cellWidthMm,
    cellHeightMm,
    gapXMm,
    gapYMm,
    paddingMm,
  ];
}

sealed class PrintTemplateElement extends Equatable {
  const PrintTemplateElement();
}

final class PrintTextFieldElement extends PrintTemplateElement {
  const PrintTextFieldElement({
    required this.fieldId,
    this.caption,
    this.fontSizePt = 10,
    this.bold = false,
    this.alignment = PrintTextAlignment.start,
    this.priority = 0,
    this.visible = true,
  });

  final String fieldId;
  final String? caption;
  final int fontSizePt;
  final bool bold;
  final PrintTextAlignment alignment;
  final int priority;
  final bool visible;

  @override
  List<Object?> get props => [
    fieldId,
    caption,
    fontSizePt,
    bold,
    alignment,
    priority,
    visible,
  ];
}

final class PrintStaticTextElement extends PrintTemplateElement {
  const PrintStaticTextElement(
    this.text, {
    this.fontSizePt = 10,
    this.bold = false,
    this.alignment = PrintTextAlignment.center,
  });

  final String text;
  final int fontSizePt;
  final bool bold;
  final PrintTextAlignment alignment;

  @override
  List<Object?> get props => [text, fontSizePt, bold, alignment];
}

final class PrintBarcodeElement extends PrintTemplateElement {
  const PrintBarcodeElement({
    required this.fieldId,
    required this.symbology,
    this.showValue = true,
    this.heightMm = 12,
  });

  final String fieldId;
  final BarcodeSymbology symbology;
  final bool showValue;
  final double heightMm;

  @override
  List<Object?> get props => [fieldId, symbology, showValue, heightMm];
}

final class PrintImageElement extends PrintTemplateElement {
  const PrintImageElement({
    required this.assetPath,
    required this.heightMm,
    this.widthMm,
    this.fit = PrintImageFit.contain,
  }) : source = PrintImageSource.asset;

  const PrintImageElement.brandLogo({
    required this.heightMm,
    this.widthMm,
    this.fit = PrintImageFit.contain,
  }) : source = PrintImageSource.brandLogo,
       assetPath = '';

  final PrintImageSource source;
  final String assetPath;
  final double? widthMm;
  final double heightMm;
  final PrintImageFit fit;

  @override
  List<Object?> get props => [source, assetPath, widthMm, heightMm, fit];
}

final class PrintDividerElement extends PrintTemplateElement {
  const PrintDividerElement({this.thicknessMm = 0.3});

  final double thicknessMm;

  @override
  List<Object?> get props => [thicknessMm];
}

final class PrintSectionElement extends PrintTemplateElement {
  PrintSectionElement({
    required this.title,
    required Iterable<PrintTemplateElement> children,
  }) : children = List.unmodifiable(children);

  final String title;
  final List<PrintTemplateElement> children;

  @override
  List<Object?> get props => [title, children];
}

extension PrintTemplateElementTree on PrintTemplateElement {
  Iterable<PrintTemplateElement> get descendants sync* {
    yield this;
    switch (this) {
      case PrintTwoColumnRowElement(:final left, :final right):
        yield* left.descendants;
        yield* right.descendants;
      case PrintSectionElement(:final children):
        for (final child in children) {
          yield* child.descendants;
        }
      default:
        break;
    }
  }
}

final class PrintTwoColumnRowElement extends PrintTemplateElement {
  const PrintTwoColumnRowElement({
    required this.left,
    required this.right,
    this.leftRatio = 1,
    this.rightRatio = 1,
  });

  final PrintTemplateElement left;
  final PrintTemplateElement right;
  final int leftRatio;
  final int rightRatio;

  @override
  List<Object?> get props => [left, right, leftRatio, rightRatio];
}

final class PrintTemplate extends Equatable {
  PrintTemplate({
    required this.id,
    required this.name,
    required this.kind,
    required this.printerRole,
    required this.widthMm,
    required this.heightMm,
    required this.schemaVersion,
    required List<PrintTemplateElement> elements,
    this.margins = const PrintMargins(),
    this.sheet,
    this.backgroundAssetPath,
  }) : elements = List.unmodifiable(elements);

  final String id;
  final String name;
  final PrintTemplateKind kind;
  final PrinterRole printerRole;
  final double widthMm;
  final double? heightMm;
  final PrintMargins margins;

  /// Database `print_templates.schema_version`; independent of codecVersion.
  final int schemaVersion;
  final List<PrintTemplateElement> elements;
  final PrintSheetLayout? sheet;
  final String? backgroundAssetPath;

  PrintTemplate copyWith({
    String? id,
    String? name,
    PrintTemplateKind? kind,
    PrinterRole? printerRole,
    double? widthMm,
    double? heightMm,
    bool clearHeight = false,
    PrintMargins? margins,
    int? schemaVersion,
    List<PrintTemplateElement>? elements,
    PrintSheetLayout? sheet,
    bool clearSheet = false,
    String? backgroundAssetPath,
    bool clearBackgroundAsset = false,
  }) {
    return PrintTemplate(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      printerRole: printerRole ?? this.printerRole,
      widthMm: widthMm ?? this.widthMm,
      heightMm: clearHeight ? null : heightMm ?? this.heightMm,
      margins: margins ?? this.margins,
      schemaVersion: schemaVersion ?? this.schemaVersion,
      elements: elements ?? this.elements,
      sheet: clearSheet ? null : sheet ?? this.sheet,
      backgroundAssetPath: clearBackgroundAsset
          ? null
          : backgroundAssetPath ?? this.backgroundAssetPath,
    );
  }

  Iterable<String> get assetPaths sync* {
    if (backgroundAssetPath case final background?) yield background;
    for (final root in elements) {
      for (final element in root.descendants.whereType<PrintImageElement>()) {
        if (element.source == PrintImageSource.asset) yield element.assetPath;
      }
    }
  }

  /// A receipt-role label without a predetermined height is continuous roll
  /// media. Other label and price-tag templates still require a fixed height.
  bool get isContinuousReceiptRoll =>
      kind == PrintTemplateKind.label &&
      printerRole == PrinterRole.receipt &&
      heightMm == null &&
      sheet == null;

  /// Physical page height. Continuous receipts are measured by the renderer.
  /// Sheet templates may omit an explicit height;
  /// in that case the grid plus margins defines the page height.
  double? get resolvedHeightMm {
    final explicitHeight = heightMm;
    if (explicitHeight != null) return explicitHeight;
    final layout = sheet;
    if (kind != PrintTemplateKind.sheet || layout == null) return null;
    return layout.rows * layout.cellHeightMm +
        (layout.rows - 1) * layout.gapYMm +
        margins.topMm +
        margins.bottomMm;
  }

  @override
  List<Object?> get props => [
    id,
    name,
    kind,
    printerRole,
    widthMm,
    heightMm,
    margins,
    schemaVersion,
    elements,
    sheet,
    backgroundAssetPath,
  ];
}
