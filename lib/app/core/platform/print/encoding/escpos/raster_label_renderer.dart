import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_svg/flutter_svg.dart' as vg;

import '../../device/printer_profile.dart';
import '../../label/label_element.dart';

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
final class RasterLabelRenderer {
  Future<RasterLabel> render(
    LabelSpec label,
    PrinterProfile profile,
  ) async {
    final width = profile.printableWidthDots ?? 480;
    const horizontalPadding = 12.0;
    const verticalPadding = 10.0;
    final layouts = <_RenderElement>[];
    var contentHeight = verticalPadding * 2;

    for (final element in label.elements) {
      if (element is LabelText) {
        final style = _style(element);
        final painter = TextPainter(
          text: TextSpan(text: element.text, style: style),
          textDirection: _direction(element.direction),
          textAlign: TextAlign.center,
          maxLines: 3,
        )..layout(maxWidth: width - horizontalPadding * 2);
        layouts.add(_RenderText(painter));
        contentHeight += painter.height + 5;
      } else if (element is LabelBarcode &&
          element.symbology.isValid(element.value)) {
        final svg = element.symbology.toSvg(
          element.value,
          width: width - horizontalPadding * 2,
          height: 112,
        );
        if (svg != null) {
          final picture = await vg.loadPicture(vg.SvgStringLoader(svg), null);
          layouts.add(_RenderBarcode(picture));
          contentHeight += 112 + (element.showValue ? 24 : 0) + 6;
        }
      }
    }

    final height = contentHeight.ceil();
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src);
    var y = verticalPadding;
    for (final item in layouts) {
      if (item is _RenderText) {
        item.painter.paint(canvas, ui.Offset(horizontalPadding, y));
        y += item.painter.height + 5;
      } else if (item is _RenderBarcode) {
        final source = item.picture.size;
        final scale = (width - horizontalPadding * 2) / source.width;
        canvas.save();
        canvas.translate(horizontalPadding, y);
        canvas.scale(scale, scale);
        canvas.drawPicture(item.picture.picture);
        canvas.restore();
        y += source.height * scale + 6;
        item.picture.picture.dispose();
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
    final rgba = data.buffer.asUint8List();
    final result = RasterLabel(
      width: width,
      height: height,
      rgba: Uint8List.fromList(rgba),
    );
    image.dispose();
    picture.dispose();
    return result;
  }

  TextDirection _direction(LabelTextDirection direction) => switch (direction) {
    LabelTextDirection.ltr => TextDirection.ltr,
    LabelTextDirection.rtl => TextDirection.rtl,
    LabelTextDirection.auto => TextDirection.rtl,
  };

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
      fontWeight: element.bold || element.role == LabelTextRole.title ||
              element.role == LabelTextRole.price
          ? FontWeight.bold
          : FontWeight.normal,
      fontFamily: element.direction == LabelTextDirection.ltr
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
  _RenderBarcode(this.picture);
  final vg.PictureInfo picture;
}
