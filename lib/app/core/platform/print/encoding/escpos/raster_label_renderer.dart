import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../device/printer_profile.dart';
import '../../label/label_element.dart';
import '../../label/label_spec.dart';

/// A rendered monochrome-ready RGBA label raster.
final class RasterLabel {
  const RasterLabel({
    required this.width,
    required this.height,
    required this.rgba,
  });
  final int width;
  final int height;
  final Uint8List rgba;
}

/// Renders vertically flowing label elements using Flutter's text engine.
class RasterLabelRenderer {
  Future<RasterLabel> render(LabelSpec label, PrinterProfile profile) async {
    final width = profile.printableWidthDots ?? 480;
    const padding = 12.0;
    final layouts = <_RenderElement>[];
    var contentHeight = 20.0;

    for (final element in label.elements) {
      if (element is LabelText) {
        final painter = TextPainter(
          text: TextSpan(text: element.text, style: _style(element)),
          textDirection: _direction(element),
          textAlign: TextAlign.center,
          maxLines: 3,
        )..layout(maxWidth: width - padding * 2);
        layouts.add(_RenderText(painter));
        contentHeight += painter.height + 5;
      } else if (element is LabelBarcode &&
          element.symbology.isValid(element.value)) {
        final svg = element.symbology.toSvg(
          element.value,
          width: width - padding * 2,
          height: 112,
        );
        if (svg != null) {
          final pictureInfo = await vg.loadPicture(SvgStringLoader(svg), null);
          layouts.add(
            _RenderBarcode(
              pictureInfo.picture,
              pictureInfo.size,
              element.showValue ? element.value : null,
            ),
          );
          contentHeight += 112 + (element.showValue ? 25 : 0) + 6;
        }
      }
    }

    final height = contentHeight.ceil();
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src);
    var y = padding;
    for (final item in layouts) {
      if (item is _RenderText) {
        item.painter.paint(canvas, ui.Offset(padding, y));
        y += item.painter.height + 5;
      } else if (item is _RenderBarcode) {
        final scale = (width - padding * 2) / item.size.width;
        canvas.save();
        canvas.translate(padding, y);
        canvas.scale(scale, scale);
        canvas.drawPicture(item.picture);
        canvas.restore();
        y += item.size.height * scale + 5;
        item.picture.dispose();
        if (item.value != null) {
          final value = TextPainter(
            text: TextSpan(
              text: item.value,
              style: const TextStyle(
                color: ui.Color(0xFF000000),
                fontSize: 18,
                fontFamily: 'IBMPlexMono',
              ),
            ),
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
          )..layout(maxWidth: width - padding * 2);
          value.paint(canvas, ui.Offset(padding, y));
          y += value.height + 5;
        }
      }
    }
    final picture = recorder.endRecording();
    final image = await picture.toImage(width, height);
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) {
      image.dispose();
      picture.dispose();
      throw StateError('Unable to read rendered label pixels.');
    }
    final result = RasterLabel(
      width: width,
      height: height,
      rgba: Uint8List.fromList(data.buffer.asUint8List()),
    );
    image.dispose();
    picture.dispose();
    return result;
  }

  TextDirection _direction(LabelText element) {
    if (element.role == LabelTextRole.code ||
        element.direction == LabelTextDirection.ltr) {
      return TextDirection.ltr;
    }
    if (element.direction == LabelTextDirection.rtl) {
      return TextDirection.rtl;
    }
    final hasRtlCharacters = element.text.runes.any(
      (rune) => rune >= 0x0590 && rune <= 0x08FF,
    );
    return hasRtlCharacters ? TextDirection.rtl : TextDirection.ltr;
  }

  TextStyle _style(LabelText element) {
    final size = switch (element.role) {
      LabelTextRole.title => 30.0,
      LabelTextRole.subtitle => 23.0,
      LabelTextRole.code => 24.0,
      LabelTextRole.price => 36.0,
      LabelTextRole.note => 18.0,
      LabelTextRole.body => 25.0,
    };
    return TextStyle(
      color: const ui.Color(0xFF000000),
      fontSize: size,
      fontWeight:
          element.bold ||
              element.role == LabelTextRole.title ||
              element.role == LabelTextRole.price
          ? FontWeight.bold
          : FontWeight.normal,
      fontFamily:
          element.role == LabelTextRole.code ||
              element.direction == LabelTextDirection.ltr
          ? 'IBMPlexMono'
          : 'IBMPlexSansArabic',
    );
  }
}

sealed class _RenderElement {}

final class _RenderText extends _RenderElement {
  _RenderText(this.painter);
  final TextPainter painter;
}

final class _RenderBarcode extends _RenderElement {
  _RenderBarcode(this.picture, this.size, this.value);
  final ui.Picture picture;
  final ui.Size size;
  final String? value;
}
