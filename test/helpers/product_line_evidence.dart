import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const productLineRouteEvidenceKey = ValueKey<String>('product-line-route');

String? productLineRouteEvidenceCase(
  double width, {
  required bool rtl,
  required bool dark,
}) {
  if (Platform.environment['CI'] != 'true') return null;
  return switch ((width, rtl, dark)) {
    (360.0, true, true) => '360-rtl-dark',
    (600.0, false, false) => '600-ltr-light',
    (900.0, true, false) => '900-rtl-light',
    (1200.0, false, false) => '1200-ltr-light',
    _ => null,
  };
}

Future<void> loadProductLineRouteEvidenceFonts() async {
  if (Platform.environment['CI'] != 'true') return;
  final sans = FontLoader('IBMPlexSansArabic');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    sans.addFont(
      rootBundle.load(
        'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-$weight.ttf',
      ),
    );
  }
  await sans.load();
  await (FontLoader('IBMPlexMono')..addFont(
        rootBundle.load('assets/fonts/IBM_Plex_Mono/IBMPlexMono-Regular.ttf'),
      ))
      .load();

  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final font = File(
    '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (await font.exists()) {
    await (FontLoader(
      'MaterialIcons',
    )..addFont(font.readAsBytes().then(ByteData.sublistView))).load();
  }
}

/// Rasterizes the normal fixture view without comparing it to a golden.
Future<void> captureProductLineEvidence(
  WidgetTester tester,
  String name, {
  Key repaintBoundary = productLineRouteEvidenceKey,
}) async {
  if (Platform.environment['CI'] != 'true') return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(repaintBoundary),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('No raster data for $name');
      final directory = Directory('product-line-evidence')
        ..createSync(recursive: true);
      await File('${directory.path}/$name.png').writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
    } finally {
      image.dispose();
    }
  });
}
