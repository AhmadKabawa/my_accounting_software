import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:barcode/barcode.dart' as barcode_lib;
import 'package:flutter/painting.dart';

import '../compose/print_composer.dart';
import '../fields/print_field.dart';
import '../template/print_template.dart';
import '../template/print_image_asset_loader.dart';

enum PrintLayoutIssueReason {
  elementDropped,
  contentOverflow,
  barcodeTooWide,
  barcodeLowDensity,
  invalidBarcode,
  invalidSheetLayout,
  compositionIssue,
  imageUnavailable,
  brandLogoUnavailable,
  printerHeadTooNarrow,
}

final class PrintLayoutIssue {
  final int sourceRecordIndex;
  const PrintLayoutIssue({
    required this.sourceRecordIndex,
    required this.recordIndex,
    required this.elementIndex,
    required this.reason,
    required this.blocking,
    this.pageWidthDots,
    this.headWidthDots,
  });

  final int recordIndex;
  final int elementIndex;
  final PrintLayoutIssueReason reason;
  final bool blocking;
  final int? pageWidthDots;
  final int? headWidthDots;
}

final class RenderedPrintPage {
  RenderedPrintPage({
    required this.widthPx,
    required this.heightPx,
    required Uint8List rgba,
    Uint8List? png,
    required this.labelCount,
  }) : rgba = Uint8List.fromList(rgba),
       _png = png == null ? null : Uint8List.fromList(png);

  final int widthPx;
  final int heightPx;
  final Uint8List rgba;
  final int labelCount;
  final Uint8List? _png;

  /// Returns the encoded preview image when PNG output was requested.
  Future<Uint8List> toPng() async {
    final png = _png;
    if (png == null) {
      throw StateError('PNG output was not requested for this print page.');
    }
    return Uint8List.fromList(png);
  }
}

final class RenderedPrintDocument {
  RenderedPrintDocument({
    required this.template,
    required this.dpi,
    required Iterable<RenderedPrintPage> pages,
    required Iterable<PrintLayoutIssue> issues,
  }) : pages = List.unmodifiable(pages),
       issues = _deduplicateIssues(issues);

  final PrintTemplate template;
  final int dpi;
  final List<RenderedPrintPage> pages;
  final List<PrintLayoutIssue> issues;

  bool get hasBlockingIssues => issues.any((issue) => issue.blocking);
}

List<PrintLayoutIssue> _deduplicateIssues(Iterable<PrintLayoutIssue> issues) {
  final seen = <(int, int, PrintLayoutIssueReason)>{};
  return List.unmodifiable(
    issues.where(
      (issue) =>
          seen.add((issue.sourceRecordIndex, issue.elementIndex, issue.reason)),
    ),
  );
}

/// Flutter raster renderer shared by preview, PDF and printer transports.
typedef PrintImageAssetResolver = Future<Uint8List?> Function(String assetPath);

final class PrintTemplateRenderer {
  PrintTemplateRenderer({this.imageResolver, this.referenceResolver});

  final Future<Uint8List?> Function(PrintImageReference)? referenceResolver;

  final PrintImageAssetResolver? imageResolver;
  Future<RenderedPrintDocument> render(
    ComposedDocument document, {
    bool includeRaster = true,
    bool includeRgba = true,
    required int dpi,
  }) async {
    if (dpi <= 0) {
      throw ArgumentError.value(dpi, 'dpi', 'Must be greater than zero.');
    }

    final template = document.template;
    final issues = <PrintLayoutIssue>[
      for (final issue in document.issues)
        PrintLayoutIssue(
          sourceRecordIndex: issue.recordIndex,
          recordIndex: issue.recordIndex,
          elementIndex: issue.elementIndex,
          reason: PrintLayoutIssueReason.compositionIssue,
          blocking: true,
        ),
    ];
    final sheet = template.kind == PrintTemplateKind.sheet
        ? template.sheet
        : null;
    if (template.kind == PrintTemplateKind.sheet &&
        !_isValidSheet(template, sheet)) {
      issues.add(
        const PrintLayoutIssue(
          sourceRecordIndex: -1,
          recordIndex: -1,
          elementIndex: -1,
          reason: PrintLayoutIssueReason.invalidSheetLayout,
          blocking: true,
        ),
      );
      return RenderedPrintDocument(
        template: template,
        dpi: dpi,
        pages: const [],
        issues: issues,
      );
    }

    final capacity = sheet == null ? 1 : sheet.columns * sheet.rows;
    final pageCount = (document.records.length + capacity - 1) ~/ capacity;
    final pages = <RenderedPrintPage>[];
    final pageWidth = _pixels(template.widthMm, dpi);
    final effectiveHeight = template.resolvedHeightMm;
    if (effectiveHeight == null && !template.isContinuousReceiptRoll) {
      return RenderedPrintDocument(
        template: template,
        dpi: dpi,
        pages: const [],
        issues: [
          ...issues,
          const PrintLayoutIssue(
            sourceRecordIndex: -1,
            recordIndex: -1,
            elementIndex: -1,
            reason: PrintLayoutIssueReason.invalidSheetLayout,
            blocking: true,
          ),
        ],
      );
    }
    final preparedRecords = <ComposedRecord, List<_CellBlock>>{};
    final loadedImages = <String, ui.Image>{};
    final references = <String, PrintImageReference>{};
    void addReference(PrintImageReference reference) {
      references[reference.cacheKey] = reference;
    }

    if (template.backgroundAssetPath case final background?) {
      addReference(PrintImageReference.asset(background));
    }
    for (final root in template.elements) {
      for (final element in root.descendants.whereType<PrintImageElement>()) {
        if (element.source == PrintImageSource.asset) {
          addReference(PrintImageReference.asset(element.assetPath));
        }
      }
    }
    void collectBrandLogos(ComposedElement element) {
      if (!element.visible) return;
      if (element.value case PrintImageValue(:final reference)) {
        addReference(reference);
      }
      element.children.forEach(collectBrandLogos);
    }

    for (final record in document.records) {
      record.elements.forEach(collectBrandLogos);
    }
    for (final reference in references.values) {
      try {
        if (!reference.isSafe) {
          throw const FormatException('Unsafe image asset path.');
        }
        final bytes = referenceResolver != null
            ? await referenceResolver!(reference)
            : reference.bucket == 'print-assets'
            ? await imageResolver?.call(reference.key)
            : null;
        if (bytes == null) {
          throw const FormatException('Image asset unavailable.');
        }
        loadedImages[reference.cacheKey] = await PrintImageAssetLoader.decode(
          bytes,
        );
      } on Object {
        if (reference.bucket != 'print-assets') continue;
        issues.add(
          const PrintLayoutIssue(
            sourceRecordIndex: -1,
            recordIndex: -1,
            elementIndex: -1,
            reason: PrintLayoutIssueReason.imageUnavailable,
            blocking: true,
          ),
        );
      }
    }

    for (var pageIndex = 0; pageIndex < pageCount; pageIndex++) {
      final int pageHeight;
      if (template.isContinuousReceiptRoll) {
        final record = document.records[pageIndex];
        final cellWidth =
            pageWidth.toDouble() -
            _pixels(template.margins.leftMm + template.margins.rightMm, dpi);
        final padding = _pixels(1, dpi).toDouble();
        final blocks = _prepareRecord(
          record,
          recordIndex: pageIndex,
          width: cellWidth,
          horizontalPadding: padding,
          dpi: dpi,
          issues: issues,
          preparedRecords: preparedRecords,
          loadedImages: loadedImages,
        );
        pageHeight =
            (_blocksHeight(blocks, padding) +
                    padding * 2 +
                    _pixels(
                      template.margins.topMm + template.margins.bottomMm,
                      dpi,
                    ))
                .ceil();
        // Bound raster memory and texture size. An oversized receipt fails
        // explicitly; never silently truncate or split it into paper sheets.
        if (pageHeight > 16384 || pageWidth * pageHeight > 16000000) {
          issues.add(
            PrintLayoutIssue(
              sourceRecordIndex: record.sourceIndex,
              recordIndex: pageIndex,
              elementIndex: -1,
              reason: PrintLayoutIssueReason.contentOverflow,
              blocking: true,
            ),
          );
          continue;
        }
      } else {
        pageHeight = _pixels(effectiveHeight!, dpi);
      }
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src);
      final background = template.backgroundAssetPath == null
          ? null
          : loadedImages[PrintImageReference.asset(
              template.backgroundAssetPath!,
            ).cacheKey];
      if (background != null) {
        canvas.drawImageRect(
          background,
          ui.Rect.fromLTWH(
            0,
            0,
            background.width.toDouble(),
            background.height.toDouble(),
          ),
          ui.Rect.fromLTWH(0, 0, pageWidth.toDouble(), pageHeight.toDouble()),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
      }
      final firstRecord = pageIndex * capacity;
      final endRecord = (firstRecord + capacity).clamp(
        0,
        document.records.length,
      );
      var labelsOnPage = 0;

      for (
        var recordIndex = firstRecord;
        recordIndex < endRecord;
        recordIndex++
      ) {
        final cell = recordIndex - firstRecord;
        final cellWidth = sheet == null
            ? pageWidth.toDouble() -
                  _pixels(
                    template.margins.leftMm + template.margins.rightMm,
                    dpi,
                  )
            : _pixels(sheet.cellWidthMm, dpi).toDouble();
        final cellHeight = sheet == null
            ? pageHeight.toDouble() -
                  _pixels(
                    template.margins.topMm + template.margins.bottomMm,
                    dpi,
                  )
            : _pixels(sheet.cellHeightMm, dpi).toDouble();
        final cellX = sheet == null
            ? _pixels(template.margins.leftMm, dpi).toDouble()
            : _pixels(
                template.margins.leftMm +
                    (cell % sheet.columns) * (sheet.cellWidthMm + sheet.gapXMm),
                dpi,
              ).toDouble();
        final cellY = sheet == null
            ? _pixels(template.margins.topMm, dpi).toDouble()
            : _pixels(
                template.margins.topMm +
                    (cell ~/ sheet.columns) *
                        (sheet.cellHeightMm + sheet.gapYMm),
                dpi,
              ).toDouble();

        _paintRecord(
          canvas,
          document.records[recordIndex],
          recordIndex: recordIndex,
          paddingMm: sheet?.paddingMm ?? 1,
          x: cellX,
          y: cellY,
          width: cellWidth,
          height: cellHeight,
          dpi: dpi,
          issues: issues,
          preparedRecords: preparedRecords,
          loadedImages: loadedImages,
        );
        labelsOnPage++;
      }

      final picture = recorder.endRecording();
      final image = await picture.toImage(pageWidth, pageHeight);
      // ESC/POS consumes RGBA directly. Only PNG encoding is optional and is
      // needed by preview/PDF paths.
      final rgbaData = includeRgba
          ? await image.toByteData(format: ui.ImageByteFormat.rawRgba)
          : null;
      final pngData = includeRaster
          ? await image.toByteData(format: ui.ImageByteFormat.png)
          : null;
      if ((includeRgba && rgbaData == null) ||
          (includeRaster && pngData == null)) {
        image.dispose();
        picture.dispose();
        throw StateError('Unable to encode rendered print page.');
      }
      pages.add(
        RenderedPrintPage(
          widthPx: pageWidth,
          heightPx: pageHeight,
          rgba: rgbaData?.buffer.asUint8List() ?? Uint8List(0),
          png: pngData?.buffer.asUint8List(),
          labelCount: labelsOnPage,
        ),
      );
      image.dispose();
      picture.dispose();
    }
    for (final loadedImage in loadedImages.values) {
      loadedImage.dispose();
    }

    return RenderedPrintDocument(
      template: template,
      dpi: dpi,
      pages: pages,
      issues: issues,
    );
  }

  void _paintRecord(
    ui.Canvas canvas,
    ComposedRecord record, {
    required double paddingMm,
    required int recordIndex,
    required double x,
    required double y,
    required double width,
    required double height,
    required int dpi,
    required List<PrintLayoutIssue> issues,
    required Map<ComposedRecord, List<_CellBlock>> preparedRecords,
    required Map<String, ui.Image> loadedImages,
  }) {
    final horizontalPadding = _pixels(paddingMm, dpi).toDouble();
    final verticalPadding = _pixels(paddingMm, dpi).toDouble();
    final blocks = _prepareRecord(
      record,
      recordIndex: recordIndex,
      width: width,
      horizontalPadding: horizontalPadding,
      dpi: dpi,
      issues: issues,
      preparedRecords: preparedRecords,
      loadedImages: loadedImages,
    );

    canvas.save();
    canvas.clipRect(ui.Rect.fromLTWH(x, y, width, height));
    final availableHeight = height - verticalPadding * 2;
    final candidates =
        <_PreparedText>[
          for (final block in blocks)
            for (final positioned in block.contents)
              if (positioned.content case final _PreparedText text) text,
        ]..sort((a, b) {
          final priority = a.priority.compareTo(b.priority);
          if (priority != 0) return priority;
          final index = b.elementIndex.compareTo(a.elementIndex);
          if (index != 0) return index;
          return b.order.compareTo(a.order);
        });

    final blockGap = _pixels(1, dpi).toDouble();
    var contentHeight = _blocksHeight(blocks, blockGap);
    // Keep the highest-priority text even when the cell cannot fit it. Lower
    // priority content may be removed, but the remaining overflow must stay
    // visible as a blocking layout issue instead of silently dropping every
    // field in the record.
    final highestPriority = candidates.isEmpty
        ? null
        : candidates.last.priority;
    for (final candidate in candidates) {
      if (contentHeight <= availableHeight) break;
      if (candidate.priority == highestPriority) break;
      candidate.dropped = true;
      issues.add(
        PrintLayoutIssue(
          sourceRecordIndex: record.sourceIndex,
          recordIndex: candidate.recordIndex,
          elementIndex: candidate.elementIndex,
          reason: PrintLayoutIssueReason.elementDropped,
          blocking: false,
        ),
      );
      contentHeight = _blocksHeight(blocks, blockGap);
    }

    if (contentHeight > availableHeight) {
      issues.add(
        PrintLayoutIssue(
          sourceRecordIndex: record.sourceIndex,
          recordIndex: recordIndex,
          elementIndex: -1,
          reason: PrintLayoutIssueReason.contentOverflow,
          blocking: true,
        ),
      );
    }

    var cursorY = y + verticalPadding;
    var paintedBlocks = 0;
    final visibleBlockCount = blocks.where((item) => item.height > 0).length;
    for (final block in blocks) {
      final blockHeight = block.height;
      if (blockHeight == 0) continue;
      for (final positioned in block.contents) {
        final item = positioned.content;
        if (item is _PreparedText && item.dropped) continue;
        item.paint(
          canvas,
          ui.Offset(x + horizontalPadding + positioned.x, cursorY),
        );
      }
      cursorY += blockHeight;
      paintedBlocks++;
      if (paintedBlocks < visibleBlockCount) {
        cursorY += blockGap;
      }
    }
    canvas.restore();
  }

  List<_CellBlock> _prepareRecord(
    ComposedRecord record, {
    required int recordIndex,
    required double width,
    required double horizontalPadding,
    required int dpi,
    required List<PrintLayoutIssue> issues,
    required Map<ComposedRecord, List<_CellBlock>> preparedRecords,
    required Map<String, ui.Image> loadedImages,
  }) {
    final contentWidth = (width - horizontalPadding * 2)
        .clamp(1.0, width)
        .toDouble();
    final blocks = preparedRecords.putIfAbsent(record, () {
      final preparedBlocks = <_CellBlock>[];
      for (var index = 0; index < record.elements.length; index++) {
        final composed = record.elements[index];
        if (!composed.visible) continue;
        final element = composed.templateElement;
        if (element is PrintTwoColumnRowElement &&
            composed.children.length == 2) {
          final totalRatio = element.leftRatio + element.rightRatio;
          final leftWidth = contentWidth * element.leftRatio / totalRatio;
          final left = _prepare(
            record.sourceIndex,
            composed.children[0],
            recordIndex: recordIndex,
            elementIndex: index,
            width: leftWidth,
            order: index * 2,
            dpi: dpi,
            issues: issues,
            loadedImages: loadedImages,
          );
          final right = _prepare(
            record.sourceIndex,
            composed.children[1],
            recordIndex: recordIndex,
            elementIndex: index,
            width: contentWidth - leftWidth,
            order: index * 2 + 1,
            dpi: dpi,
            issues: issues,
            loadedImages: loadedImages,
          );
          preparedBlocks.add(
            _CellBlock([
              if (left != null) _PositionedContent(left, 0),
              if (right != null) _PositionedContent(right, leftWidth),
            ]),
          );
        } else {
          final preparedContent = _prepare(
            record.sourceIndex,
            composed,
            recordIndex: recordIndex,
            elementIndex: index,
            width: contentWidth,
            order: index * 2,
            dpi: dpi,
            issues: issues,
            loadedImages: loadedImages,
          );
          if (preparedContent != null) {
            preparedBlocks.add(
              _CellBlock([_PositionedContent(preparedContent, 0)]),
            );
          }
        }
      }
      return preparedBlocks;
    });
    // Dropped state is cell-specific. Reset it before reusing the immutable
    // prepared layout for another printed copy of the same source record.
    for (final block in blocks) {
      for (final positioned in block.contents) {
        final content = positioned.content;
        if (content is _PreparedText) content.dropped = false;
      }
    }

    return blocks;
  }

  _PreparedContent? _prepare(
    int sourceIndex,
    ComposedElement element, {
    required int recordIndex,
    required int elementIndex,
    required double width,
    required int order,
    required int dpi,
    required List<PrintLayoutIssue> issues,
    required Map<String, ui.Image> loadedImages,
  }) {
    if (!element.visible) return null;
    final templateElement = element.templateElement;
    if (templateElement is PrintImageElement) {
      final reference = templateElement.source == PrintImageSource.asset
          ? PrintImageReference.asset(templateElement.assetPath)
          : switch (element.value) {
              PrintImageValue(:final reference) => reference,
              _ => null,
            };
      final image = loadedImages[reference?.cacheKey];
      if (image == null &&
          templateElement.source == PrintImageSource.brandLogo) {
        issues.add(
          PrintLayoutIssue(
            sourceRecordIndex: sourceIndex,
            recordIndex: recordIndex,
            elementIndex: elementIndex,
            reason: PrintLayoutIssueReason.brandLogoUnavailable,
            blocking: false,
          ),
        );
      }
      if (image == null) return null;
      return _PreparedImage(
        image: image,
        availableWidth: width,
        targetWidth: templateElement.widthMm == null
            ? width
            : _pixels(
                templateElement.widthMm!,
                dpi,
              ).toDouble().clamp(1.0, width).toDouble(),
        targetHeight: _pixels(templateElement.heightMm, dpi).toDouble(),
        fit: templateElement.fit,
      );
    }
    if (templateElement is PrintDividerElement) {
      return _PreparedDivider(
        width,
        _pixels(templateElement.thicknessMm, dpi).toDouble(),
      );
    }
    if (templateElement is PrintSectionElement ||
        templateElement is PrintTwoColumnRowElement) {
      final prepared = <_CellBlock>[];
      final row = templateElement is PrintTwoColumnRowElement
          ? templateElement
          : null;
      final leftWidth = row == null
          ? width
          : width * row.leftRatio / (row.leftRatio + row.rightRatio);
      final rowContents = <_PositionedContent>[];
      for (final (index, child) in element.children.indexed) {
        final childWidth = row == null || index == 0
            ? leftWidth
            : width - leftWidth;
        final content = _prepare(
          sourceIndex,
          child,
          recordIndex: recordIndex,
          elementIndex: elementIndex,
          width: childWidth,
          order: order + index,
          dpi: dpi,
          issues: issues,
          loadedImages: loadedImages,
        );
        if (content == null) continue;
        if (row == null) {
          prepared.add(_CellBlock([_PositionedContent(content, 0)]));
        } else {
          rowContents.add(
            _PositionedContent(content, index == 0 ? 0 : leftWidth),
          );
        }
      }
      if (rowContents.isNotEmpty) prepared.add(_CellBlock(rowContents));
      if (prepared.isEmpty) return null;
      if (templateElement is PrintSectionElement &&
          templateElement.title.trim().isNotEmpty) {
        prepared.insert(
          0,
          _CellBlock([
            _PositionedContent(
              _text(
                templateElement.title,
                width: width,
                fontSize: 10 * dpi / 72,
                bold: true,
                alignment: PrintTextAlignment.start,
                priority: 0,
                recordIndex: recordIndex,
                elementIndex: elementIndex,
                order: order,
              ),
              0,
            ),
          ]),
        );
      }
      return _PreparedGroup(prepared, dpi / 72);
    }
    if (templateElement is PrintStaticTextElement) {
      return _text(
        templateElement.text,
        width: width,
        fontSize: templateElement.fontSizePt * dpi / 72,
        bold: templateElement.bold,
        alignment: templateElement.alignment,
        priority: 0,
        recordIndex: recordIndex,
        elementIndex: elementIndex,
        order: order,
      );
    }
    if (templateElement is PrintTextFieldElement) {
      final value = element.value;
      if (value == null) return null;
      final text = _formatValue(value);
      final caption = templateElement.caption;
      final display = caption == null || caption.isEmpty
          ? text
          : '$caption: $text';
      return _text(
        display,
        width: width,
        fontSize: templateElement.fontSizePt * dpi / 72,
        bold: templateElement.bold,
        alignment: templateElement.alignment,
        strikeThrough: value is PrintMoneyValue && value.strikeThrough,
        priority: templateElement.priority,
        recordIndex: recordIndex,
        elementIndex: elementIndex,
        order: order,
        mono:
            templateElement.fieldId == 'sku' ||
            templateElement.fieldId == 'barcode',
      );
    }
    if (templateElement is PrintBarcodeElement) {
      final value = element.value;
      if (value is! PrintBarcodeValue) return null;
      final requestedHeight = _pixels(templateElement.heightMm, dpi);
      final bars = templateElement.symbology
          .makeBars(
            value.value,
            width: width,
            height: requestedHeight.toDouble(),
          )
          .whereType<barcode_lib.BarcodeBar>()
          .toList(growable: false);
      if (bars.isEmpty) {
        issues.add(
          PrintLayoutIssue(
            sourceRecordIndex: sourceIndex,
            recordIndex: recordIndex,
            elementIndex: elementIndex,
            reason: PrintLayoutIssueReason.invalidBarcode,
            blocking: true,
          ),
        );
        return null;
      }
      final moduleWidth = bars
          .map((bar) => bar.width)
          .where((barWidth) => barWidth > 0)
          .reduce((a, b) => a < b ? a : b);
      final minLeft = bars
          .map((bar) => bar.left)
          .reduce((a, b) => a < b ? a : b);
      final maxRight = bars
          .map((bar) => bar.right)
          .reduce((a, b) => a > b ? a : b);
      // Both quiet zones scale with the module. Include them before rounding
      // down so short codes can use the next smaller whole-dot module.
      const quietModules = 10;
      final symbolModules = ((maxRight - minLeft) / moduleWidth).round();
      final totalModules = symbolModules + 2 * quietModules;
      final integerModule = (width / totalModules).floorToDouble();
      if (integerModule < 1) {
        issues.add(
          PrintLayoutIssue(
            sourceRecordIndex: sourceIndex,
            recordIndex: recordIndex,
            elementIndex: elementIndex,
            reason: PrintLayoutIssueReason.barcodeTooWide,
            blocking: true,
          ),
        );
        return _PreparedBarcode.empty(recordIndex, elementIndex);
      }
      if (dpi <= 203 && integerModule < 2) {
        issues.add(
          PrintLayoutIssue(
            sourceRecordIndex: sourceIndex,
            recordIndex: recordIndex,
            elementIndex: elementIndex,
            reason: PrintLayoutIssueReason.barcodeLowDensity,
            blocking: false,
          ),
        );
      }
      final scale = integerModule / moduleWidth;
      final quietZone = integerModule * quietModules;
      final symbolWidth = totalModules * integerModule;
      final valuePainter = templateElement.showValue
          ? _makeTextPainter(
              value.value,
              width: width,
              fontSize: 10 * dpi / 72,
              bold: false,
              alignment: PrintTextAlignment.center,
              mono: true,
            )
          : null;
      return _PreparedBarcode(
        bars: bars,
        minLeft: minLeft,
        scale: scale,
        quietZone: quietZone,
        symbolWidth: symbolWidth,
        availableWidth: width,
        symbolHeight: bars
            .map((bar) => bar.bottom)
            .reduce((a, b) => a > b ? a : b),
        valuePainter: valuePainter,
        valueHeight: valuePainter?.height ?? 0,
        recordIndex: recordIndex,
        elementIndex: elementIndex,
      );
    }
    return null;
  }

  _PreparedText _text(
    String value, {
    required double width,
    required double fontSize,
    required bool bold,
    required PrintTextAlignment alignment,
    required int priority,
    required int recordIndex,
    required int elementIndex,
    required int order,
    bool strikeThrough = false,
    bool mono = false,
  }) {
    final painter = _makeTextPainter(
      value,
      width: width,
      fontSize: fontSize,
      bold: bold,
      alignment: alignment,
      strikeThrough: strikeThrough,
      mono: mono,
    );
    return _PreparedText(
      painter: painter,
      priority: priority,
      recordIndex: recordIndex,
      elementIndex: elementIndex,
      order: order,
    );
  }

  TextPainter _makeTextPainter(
    String value, {
    required double width,
    required double fontSize,
    required bool bold,
    required PrintTextAlignment alignment,
    bool strikeThrough = false,
    bool mono = false,
    ui.Color color = const ui.Color(0xFF000000),
  }) {
    final rtl = value.runes.any((rune) => rune >= 0x0590 && rune <= 0x08FF);
    final textAlignment = switch (alignment) {
      PrintTextAlignment.start => TextAlign.start,
      PrintTextAlignment.center => TextAlign.center,
      PrintTextAlignment.end => TextAlign.end,
    };
    return TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          decoration: strikeThrough ? TextDecoration.lineThrough : null,
          color: color,
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          fontFamily: mono ? 'IBMPlexMono' : 'IBMPlexSansArabic',
        ),
      ),
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      textAlign: textAlignment,
    )..layout(minWidth: width, maxWidth: width);
  }

  String _formatValue(PrintValue value) => switch (value) {
    PrintTextValue() => value.value,
    PrintMoneyValue() => value.formatForPrint(),
    PrintBarcodeValue() => value.value,
    PrintListValue() => value.values.join(' / '),
    PrintImageValue() => '',
  };

  double _blocksHeight(List<_CellBlock> blocks, double gap) {
    final visibleBlocks = blocks.where((block) => block.height > 0).toList();
    if (visibleBlocks.isEmpty) return 0;
    final totalHeight = visibleBlocks.fold<double>(
      0,
      (sum, block) => sum + block.height,
    );
    return totalHeight + gap * (visibleBlocks.length - 1);
  }

  bool _isValidSheet(PrintTemplate template, PrintSheetLayout? sheet) {
    if (sheet == null ||
        sheet.columns < 1 ||
        sheet.rows < 1 ||
        sheet.cellWidthMm <= 0 ||
        sheet.cellHeightMm <= 0 ||
        sheet.gapXMm < 0 ||
        sheet.gapYMm < 0 ||
        !sheet.cellWidthMm.isFinite ||
        !sheet.cellHeightMm.isFinite ||
        !sheet.gapXMm.isFinite ||
        !sheet.gapYMm.isFinite) {
      return false;
    }
    final gridWidth =
        sheet.columns * sheet.cellWidthMm + (sheet.columns - 1) * sheet.gapXMm;
    final gridHeight =
        sheet.rows * sheet.cellHeightMm + (sheet.rows - 1) * sheet.gapYMm;
    return gridWidth <=
            template.widthMm -
                template.margins.leftMm -
                template.margins.rightMm &&
        gridHeight <=
            (template.resolvedHeightMm ?? 0) -
                template.margins.topMm -
                template.margins.bottomMm;
  }

  int _pixels(double millimetres, int dpi) => (millimetres * dpi / 25.4).ceil();
}

final class _PreparedDivider extends _PreparedContent {
  _PreparedDivider(this.width, this.height);

  final double width;
  @override
  final double height;

  @override
  void paint(ui.Canvas canvas, ui.Offset offset) =>
      canvas.drawRect(offset & ui.Size(width, height), ui.Paint());
}

final class _PreparedGroup extends _PreparedContent {
  _PreparedGroup(this.blocks, this.gap);

  final List<_CellBlock> blocks;
  final double gap;

  @override
  double get height =>
      blocks.fold(0.0, (sum, block) => sum + block.height) +
      gap * (blocks.length - 1);

  @override
  void paint(ui.Canvas canvas, ui.Offset offset) {
    var y = offset.dy;
    for (final block in blocks) {
      for (final item in block.contents) {
        item.content.paint(canvas, ui.Offset(offset.dx + item.x, y));
      }
      y += block.height + gap;
    }
  }
}

final class _PreparedImage extends _PreparedContent {
  _PreparedImage({
    required this.image,
    required this.availableWidth,
    required this.targetWidth,
    required this.targetHeight,
    required this.fit,
  });

  final ui.Image image;
  final double availableWidth;
  final double targetWidth;
  final double targetHeight;
  final PrintImageFit fit;

  @override
  double get height => targetHeight;

  @override
  void paint(ui.Canvas canvas, ui.Offset offset) {
    final sourceSize = ui.Size(image.width.toDouble(), image.height.toDouble());
    final destinationSize = ui.Size(targetWidth, targetHeight);
    final boxFit = switch (fit) {
      PrintImageFit.contain => BoxFit.contain,
      PrintImageFit.cover => BoxFit.cover,
      PrintImageFit.fill => BoxFit.fill,
    };
    final fitted = applyBoxFit(boxFit, sourceSize, destinationSize);
    final source = Alignment.center.inscribe(
      fitted.source,
      ui.Offset.zero & sourceSize,
    );
    final destination = Alignment.center.inscribe(
      fitted.destination,
      ui.Rect.fromLTWH(
        offset.dx + (availableWidth - targetWidth) / 2,
        offset.dy,
        targetWidth,
        targetHeight,
      ),
    );
    canvas.save();
    canvas.clipRect(
      ui.Rect.fromLTWH(offset.dx, offset.dy, availableWidth, targetHeight),
    );
    canvas.drawImageRect(
      image,
      source,
      destination,
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    canvas.restore();
  }
}

sealed class _PreparedContent {
  double get height;
  void paint(ui.Canvas canvas, ui.Offset offset);
}

final class _PreparedText extends _PreparedContent {
  _PreparedText({
    required this.painter,
    required this.priority,
    required this.recordIndex,
    required this.elementIndex,
    required this.order,
  });

  final TextPainter painter;
  final int priority;
  final int recordIndex;
  final int elementIndex;
  final int order;
  bool dropped = false;

  @override
  double get height => painter.height + 2;

  @override
  void paint(ui.Canvas canvas, ui.Offset offset) {
    painter.paint(canvas, offset);
  }
}

final class _PreparedBarcode extends _PreparedContent {
  _PreparedBarcode({
    required this.bars,
    required this.minLeft,
    required this.scale,
    required this.quietZone,
    required this.symbolWidth,
    required this.availableWidth,
    required this.symbolHeight,
    required this.valuePainter,
    required this.valueHeight,
    required this.recordIndex,
    required this.elementIndex,
  });

  _PreparedBarcode.empty(this.recordIndex, this.elementIndex)
    : bars = const [],
      minLeft = 0,
      scale = 1,
      quietZone = 0,
      symbolWidth = 0,
      availableWidth = 0,
      symbolHeight = 0,
      valuePainter = null,
      valueHeight = 0;

  final List<barcode_lib.BarcodeBar> bars;
  final double minLeft;
  final double scale;
  final double quietZone;
  final double symbolWidth;
  final double availableWidth;
  final double symbolHeight;
  final TextPainter? valuePainter;
  final double valueHeight;
  final int recordIndex;
  final int elementIndex;

  @override
  double get height =>
      symbolHeight + (valuePainter == null ? 0 : valueHeight + 4);

  @override
  void paint(ui.Canvas canvas, ui.Offset offset) {
    final startX = offset.dx + (availableWidth - symbolWidth) / 2;
    for (final bar in bars) {
      if (!bar.black) continue;
      final rect = ui.Rect.fromLTWH(
        startX + quietZone + ((bar.left - minLeft) * scale).roundToDouble(),
        offset.dy + bar.top,
        (bar.width * scale).roundToDouble(),
        bar.height,
      );
      canvas.drawRect(rect, ui.Paint()..color = const ui.Color(0xFF000000));
    }
    final painter = valuePainter;
    if (painter != null) {
      painter.paint(canvas, ui.Offset(offset.dx, offset.dy + symbolHeight + 4));
    }
  }
}

final class _PositionedContent {
  const _PositionedContent(this.content, this.x);

  final _PreparedContent content;
  final double x;
}

final class _CellBlock {
  _CellBlock(this.contents);

  final List<_PositionedContent> contents;

  double get height {
    final visible = contents
        .where(
          (item) =>
              item.content is! _PreparedText ||
              !(item.content as _PreparedText).dropped,
        )
        .map((item) => item.content.height);
    return visible.isEmpty ? 0 : visible.reduce((a, b) => a > b ? a : b);
  }
}
