import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/pos_layout/pos_layout.dart';

void main() {
  testWidgets('catalog scroll hides the header and keeps payment visible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: PosLayout(
        scrollHeader: true,
        catalogFirst: true,
        header: const Text('shift'),
        cartHeader: const Text('invoice'),
        cart: ListView.builder(
          primary: false,
          itemCount: 100,
          itemBuilder: (_, i) => Text('line $i'),
        ),
        summary: const Text('pay'),
        catalog: ListView.builder(
          primary: true,
          itemCount: 150,
          itemBuilder: (_, i) => Text('product $i'),
        ),
      ),
    ));
    final pay = tester.getCenter(find.text('pay'));
    await tester.drag(find.text('product 10'), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('shift').hitTestable(), findsNothing);
    expect(find.text('invoice').hitTestable(), findsOneWidget);
    expect(find.text('line 0').hitTestable(), findsOneWidget);
    expect(tester.getCenter(find.text('pay')), pay);
    expect(find.text('product 0').hitTestable(), findsNothing);
  });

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

  for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'POS layout remains usable in $direction and $brightness',
        (tester) async {
          tester.view.physicalSize = const Size(900, 700);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(brightness: brightness),
              home: Directionality(
                textDirection: direction,
                child: MediaQuery(
                  data: MediaQueryData.fromView(tester.view).copyWith(
                    textScaler: const TextScaler.linear(1.3),
                  ),
                  child: PosLayout(
                    header: const Text('shift'),
                    scanInput: const Text('scan'),
                    cartHeader: const Text('cart header'),
                    cart: ListView(
                      children: const [Text('line 1'), Text('line 2')],
                    ),
                    summary: const Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [Text('total'), SizedBox(height: 64, child: Text('pay'))],
                    ),
                    catalog: const Text('catalog'),
                    mobileCatalogAction: const Text('search'),
                  ),
                ),
              ),
            ),
          );

          expect(find.text('shift'), findsOneWidget);
          expect(find.text('scan'), findsOneWidget);
          expect(find.text('cart header'), findsOneWidget);
          expect(find.text('catalog'), findsOneWidget);
          expect(find.text('total'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('POS layout tolerates enlarged text on a compact terminal', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData.fromView(tester.view).copyWith(
            textScaler: const TextScaler.linear(1.5),
          ),
          child: const PosLayout(
            header: Text('shift'),
            scanInput: Text('scan'),
            cartHeader: Text('cart'),
            cart: Text('basket'),
            summary: Text('payment'),
            catalog: Text('catalog'),
            mobileCatalogAction: Text('search'),
          ),
        ),
      ),
    );

    expect(find.text('search'), findsOneWidget);
    expect(find.text('catalog'), findsNothing);
    expect(find.text('payment'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
    testWidgets('catalog leads in $direction until the pane narrows', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Widget host(double width) => MaterialApp(
        home: Directionality(
          textDirection: direction,
          child: Align(
            child: SizedBox(
              width: width,
              child: PosLayout(
                catalogFirst: true,
                compactMode: width < PosLayout.wideBreakpoint,
                header: const Text('shift'),
                cart: const Text('basket'),
                summary: const Text('pay'),
                catalog: const Text('catalog'),
                mobileCatalogAction: const Text('search'),
              ),
            ),
          ),
        ),
      );

      await tester.pumpWidget(host(1100));
      final catalog = tester.getCenter(find.text('catalog')).dx;
      final basket = tester.getCenter(find.text('basket')).dx;
      expect(catalog < basket, direction == TextDirection.ltr);
      expect(find.text('search'), findsNothing);
      await tester.pumpWidget(host(760));
      expect(find.text('catalog'), findsNothing);
      expect(find.text('search'), findsOneWidget);
      expect(find.text('pay'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
