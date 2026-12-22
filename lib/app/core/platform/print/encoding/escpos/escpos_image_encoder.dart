import 'dart:math' as math;
import 'dart:typed_data';

import '../../device/printer_role_settings.dart';
import '../../render/print_template_renderer.dart';
import 'escpos_raster_packer.dart';

/// Converts the common rendered RGBA pages into ESC/POS raster commands.
final class EscPosImageEncoder {
  Uint8List encode(
    RenderedPrintDocument document, {
    required PrinterRoleSettings settings,
    int startPage = 0,
  }) {
    if (startPage < 0 || startPage >= document.pages.length) {
      throw RangeError.range(
        startPage,
        0,
        document.pages.length - 1,
        'startPage',
      );
    }

    if (!settings.feedMm.isFinite ||
        settings.feedMm < 0 ||
        settings.feedMm > PrinterRoleSettings.maxFeedMm) {
      throw ArgumentError.value(settings.feedMm, 'feedMm');
    }
    final feedDots = (settings.feedMm * document.dpi / 25.4).round();
    final output = BytesBuilder(copy: false)..add([0x1B, 0x40]);
    for (var index = startPage; index < document.pages.length; index++) {
      final page = document.pages[index];
      final width =
          settings.printableWidthDots ??
          PrinterRoleSettings.defaultPrintableWidthDots;
      if (width <= 0 ||
          width > 65535 ||
          page.widthPx > width ||
          page.heightPx > 65535) {
        throw ArgumentError('ESC/POS raster dimensions are out of range.');
      }
      final pixels = _calibrate(
        page,
        targetWidth: width,
        dpi: document.dpi,
        offsetXMm: settings.calibrationOffsetXMm,
        offsetYMm: settings.calibrationOffsetYMm,
      );
      output.add(
        EscPosRasterPacker.pack(
          rgba: pixels,
          width: width,
          height: page.heightPx,
        ),
      );
      for (var remaining = feedDots; remaining > 0; remaining -= 255) {
        output.add([0x1B, 0x4A, math.min(remaining, 255)]);
      }
    }
    if (settings.cutAfterPrint) {
      output.add([0x1D, 0x56, 0x00]);
    }
    return output.takeBytes();
  }

  Uint8List _calibrate(
    RenderedPrintPage page, {
    required int targetWidth,
    required int dpi,
    required double offsetXMm,
    required double offsetYMm,
  }) {
    final result = Uint8List(targetWidth * page.heightPx * 4);
    for (var index = 0; index < result.length; index += 4) {
      result[index] = 255;
      result[index + 1] = 255;
      result[index + 2] = 255;
      result[index + 3] = 255;
    }

    final offsetX =
        ((targetWidth - page.widthPx) / 2).round() +
        (offsetXMm * dpi / 25.4).round();
    final offsetY = (offsetYMm * dpi / 25.4).round();
    for (var sourceY = 0; sourceY < page.heightPx; sourceY++) {
      final targetY = sourceY + offsetY;
      if (targetY < 0 || targetY >= page.heightPx) continue;
      for (var sourceX = 0; sourceX < page.widthPx; sourceX++) {
        final targetX = sourceX + offsetX;
        if (targetX < 0 || targetX >= targetWidth) continue;
        final sourceOffset = (sourceY * page.widthPx + sourceX) * 4;
        final targetOffset = (targetY * targetWidth + targetX) * 4;
        result[targetOffset] = page.rgba[sourceOffset];
        result[targetOffset + 1] = page.rgba[sourceOffset + 1];
        result[targetOffset + 2] = page.rgba[sourceOffset + 2];
        result[targetOffset + 3] = page.rgba[sourceOffset + 3];
      }
    }
    return result;
  }
}
