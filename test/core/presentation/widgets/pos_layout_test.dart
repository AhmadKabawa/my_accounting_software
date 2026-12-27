import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/pos_layout/pos_layout.dart';

void main() {
  for (final width in [360.0, 600.0, 900.0, 1200.0, 1366.0, 1920.0]) {
    testWidgets('POS layout adapts at width $width', (tester) async {
      tester.view.physicalSize = Size(width, width == 1366 ? 768 : 840);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: PosLayout(
            header: const Text('shift'),
            scanInput: const Text('scan'),
            cartHeader: const Text('cart header'),
            cart: ListView.builder(
              itemCount: width == 1366 ? 5 : 100,
              itemBuilder: (_, index) => Text('line $index'),
            ),
            summary: const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('payment'),
                Text('total'),
                SizedBox(height: 64, child: Text('pay')),
              ],
            ),
            catalog: const Text('catalog'),
            mobileCatalogAction: const Text('search catalog'),
          ),
        ),
      );

      final compact = width < PosLayout.wideBreakpoint;
      expect(find.text('shift'), findsOneWidget);
      expect(find.text('scan'), findsOneWidget);
      expect(find.text('cart header'), findsOneWidget);
      expect(find.text('payment'), findsOneWidget);
      if (width == 1366) {
        for (var index = 0; index < 5; index++) {
          expect(find.text('line $index'), findsOneWidget);
        }
        expect(find.text('total'), findsOneWidget);
        expect(find.text('pay'), findsOneWidget);
      }
      expect(find.text('catalog'), compact ? findsNothing : findsOneWidget);
      expect(
        find.text('search catalog'),
        compact ? findsOneWidget : findsNothing,
      );
      expect(tester.takeException(), isNull);

      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(find.text('payment'), findsOneWidget);
    });
  }

  testWidgets('600px landscape remains compact', (tester) async {
    tester.view.physicalSize = const Size(600, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: PosLayout(
          header: Text('shift'),
          cart: Text('cart'),
          summary: Text('payment'),
          catalog: Text('catalog'),
          mobileCatalogAction: Text('search'),
        ),
      ),
    );

    expect(find.text('catalog'), findsNothing);
    expect(find.text('search'), findsOneWidget);
    expect(find.text('payment'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
