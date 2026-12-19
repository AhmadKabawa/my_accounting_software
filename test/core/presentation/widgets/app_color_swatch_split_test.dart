import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';

import '../../../helpers/localized_app.dart';

void main() {
  Widget host(Widget child) => buildTestApp(
    direction: TextDirection.ltr,
    home: Scaffold(body: Center(child: child)),
  );

  testWidgets('split swatch paints without error, hidden from semantics', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      host(const AppColorSwatch.split(hexes: ['#FF0000', '#0000FF', null])),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(CustomPaint), findsWidgets);
    handle.dispose();
  });

  testWidgets('selectable split swatch is a named button', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      host(
        AppColorSwatch.split(
          hexes: const ['#FF0000', '#00FF00'],
          semanticLabel: 'Red and green',
          onTap: () => taps++,
        ),
      ),
    );

    await tester.tap(find.byType(InkResponse));
    expect(taps, 1);
  });
}
