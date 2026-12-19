import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:barcode/barcode.dart' as barcode_lib;
import 'package:flutter/painting.dart';

import '../compose/print_composer.dart';
import '../fields/print_field.dart';
import '../template/print_template.dart';
import '../template/print_image_loader.dart';
import '../template/print_template_limits.dart';

enum PrintLayoutIssueReason {
  elementDropped,
  contentOverflow,
  barcodeTooWide,
  barcodeLowDensity,
  invalidBarcode,
  invalidSheetLayout,
  compositionIssue,
  imageAssetUnavailable,
}

final class PrintLayoutIssue {
  final int sourceRecordIndex;
  const PrintLayoutIssue({
    required this.sourceRecordIndex,
    required this.recordIndex,
    required this.elementIndex,
    required this.reason,
    required this.blocking,
  });

  final int recordIndex;
  final int elementIndex;
  final PrintLayoutIssueReason reason;
  final bool blocking;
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

List<PrintLayoutIssue> _deduplicateIssues(
  Iterable<PrintLayoutIssue> issues,
) {
  final seen = <(int, int, PrintLayoutIssueReason)>{};
  return List.unmodifiable(
    issues.where(
      (issue) => seen.add((
        issue.sourceRecordIndex,
        issue.elementIndex,
        issue.reason,
      )),
    ),
  );
}

/// Flutter raster renderer shared by preview, PDF and printer transports.
final class PrintTemplateRenderer {
  const PrintTemplateRenderer({this.imageLoader});

  final PrintImageLoader? imageLoader;

  Future<RenderedPrintDocument> render(
    ComposedDocument document, {
    bool includeRaster = true,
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
    final images = <String, ui.Image>{};
    final imagePaths = <String>{
      if (template.background != null) template.background!.assetPath,
      for (final element in template.elements) ..._imagePaths(element),
    };
    final failedImages = <String>{};
    var decodedImagePixels = 0;
    if (imagePaths.length > PrintTemplateLimits.maxImageAssetsPerTemplate) {
      failedImages.addAll(imagePaths);
    } else {
      for (final path in imagePaths) {
        final loader = imageLoader;
        if (loader == null) {
          failedImages.add(path);
          continue;
        }
        try {
          final image = await loader.load(path);
          final nextPixels = decodedImagePixels + image.width * image.height;
          if (nextPixels > PrintTemplateLimits.maxTemplateImagePixels) {
            image.dispose();
            failedImages.add(path);
            continue;
          }
          decodedImagePixels = nextPixels;
          images[path] = image;
        } on Object {
          failedImages.add(path);
        }
      }
    }
    if (template.background != null &&
        (failedImages.contains(template.background!.assetPath) ||
            !images.containsKey(template.background!.assetPath))) {
      issues.add(
        const PrintLayoutIssue(
          sourceRecordIndex: -1,
          recordIndex: -1,
          elementIndex: -1,
          reason: PrintLayoutIssueReason.imageAssetUnavailable,
          blocking: true,
        ),
      );
    }
    try {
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
    if (effectiveHeight == null) {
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
    final pageHeight = _pixels(effectiveHeight, dpi);
    final preparedRecords = <ComposedRecord, List<_CellBlock>>{};

    for (var pageIndex = 0; pageIndex < pageCount; pageIndex++) {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src);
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
          images: images,
          background: template.background,
        );
        labelsOnPage++;
      }

      final picture = recorder.endRecording();
      final image = await picture.toImage(pageWidth, pageHeight);
      // ESC/POS consumes RGBA directly. Only PNG encoding is optional and is
      // needed by preview/PDF paths.
      final rgbaData = await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      final pngData = includeRaster
          ? await image.toByteData(format: ui.ImageByteFormat.png)
          : null;
      if (rgbaData == null || (includeRaster && pngData == null)) {
        image.dispose();
        picture.dispose();
        throw StateError('Unable to encode rendered print page.');
      }
      pages.add(
        RenderedPrintPage(
          widthPx: pageWidth,
          heightPx: pageHeight,
          rgba: rgbaData.buffer.asUint8List(),
          png: pngData?.buffer.asUint8List(),
          labelCount: labelsOnPage,
        ),
      );
      image.dispose();
      picture.dispose();
    }

    return RenderedPrintDocument(
      template: template,
      dpi: dpi,
      pages: pages,
      issues: issues,
    );
    } finally {
      for (final image in images.values) {
        image.dispose();
      }
    }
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
    required Map<String, ui.Image> images,
    required PrintTemplateBackground? background,
  }) {
    final horizontalPadding = _pixels(paddingMm, dpi).toDouble();
    final verticalPadding = _pixels(paddingMm, dpi).toDouble();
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
            images: images,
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
            images: images,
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
            images: images,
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

    canvas.save();
    canvas.clipRect(ui.Rect.fromLTWH(x, y, width, height));
    final backgroundImage = background == null
        ? null
        : images[background.assetPath];
    if (background != null && backgroundImage != null) {
      _paintImage(
        canvas,
        backgroundImage,
        ui.Rect.fromLTWH(x, y, width, height),
        background.fit,
      );
    }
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

  _PreparedContent? _prepare(
    int sourceIndex,
    ComposedElement element, {
    required int recordIndex,
    required int elementIndex,
    required double width,
    required int order,
    required int dpi,
    required List<PrintLayoutIssue> issues,
    required Map<String, ui.Image> images,
  }) {
    if (!element.visible) return null;
    final templateElement = element.templateElement;
    if (templateElement is PrintImageElement) {
      final image = images[templateElement.assetPath];
      if (image == null) {
        issues.add(
          PrintLayoutIssue(
            sourceRecordIndex: sourceIndex,
            recordIndex: recordIndex,
            elementIndex: elementIndex,
            reason: PrintLayoutIssueReason.imageAssetUnavailable,
            blocking: true,
          ),
        );
        return null;
      }
      return _PreparedImage(
        image: image,
        availableWidth: width,
        targetWidth: _pixels(templateElement.widthMm, dpi).toDouble(),
        targetHeight: _pixels(templateElement.heightMm, dpi).toDouble(),
        fit: templateElement.fit,
      );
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
    bool mono = false,
  }) {
    final painter = _makeTextPainter(
      value,
      width: width,
      fontSize: fontSize,
      bold: bold,
      alignment: alignment,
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

sealed class _PreparedContent {
  double get height;
  void paint(ui.Canvas canvas, ui.Offset offset);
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
    final width = targetWidth.clamp(1.0, availableWidth).toDouble();
    final destination = ui.Rect.fromLTWH(
      offset.dx + (availableWidth - width) / 2,
      offset.dy,
      width,
      targetHeight,
    );
    _paintImage(canvas, image, destination, fit);
  }
}

void _paintImage(
  ui.Canvas canvas,
  ui.Image image,
  ui.Rect destination,
  PrintImageFit fit,
) {
  final source = ui.Rect.fromLTWH(
    0, 0, image.width.toDouble(), image.height.toDouble(),
  );
  final widthScale = destination.width / source.width;
  final heightScale = destination.height / source.height;
  if (fit == PrintImageFit.fill) {
    canvas.drawImageRect(
      image, source, destination,
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    return;
  }
  final scale = fit == PrintImageFit.contain
      ? (widthScale < heightScale ? widthScale : heightScale)
      : (widthScale > heightScale ? widthScale : heightScale);
  if (fit == PrintImageFit.contain) {
    final width = source.width * scale;
    final height = source.height * scale;
    final target = ui.Rect.fromLTWH(
      destination.left + (destination.width - width) / 2,
      destination.top + (destination.height - height) / 2,
      width,
      height,
    );
    canvas.drawImageRect(
      image, source, target,
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    return;
  }
  final cropWidth = destination.width / scale;
  final cropHeight = destination.height / scale;
  final crop = ui.Rect.fromLTWH(
    (source.width - cropWidth) / 2,
    (source.height - cropHeight) / 2,
    cropWidth,
    cropHeight,
  );
  canvas.drawImageRect(
    image, crop, destination,
    ui.Paint()..filterQuality = ui.FilterQuality.medium,
  );
}

Iterable<String> _imagePaths(PrintTemplateElement element) sync* {
  if (element is PrintImageElement) {
    yield element.assetPath;
  } else if (element is PrintTwoColumnRowElement) {
    yield* _imagePaths(element.left);
    yield* _imagePaths(element.right);
  }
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
