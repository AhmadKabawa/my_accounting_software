import 'package:accounting_software/app/core/presentation/widgets/app_card/app_product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/localized_app.dart';

void main() {
  setUp(() => useTranslations(const Locale('ar')));
  for (final layout in ProductCardLayout.values) {
    testWidgets('product media and option slots in $layout', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.rtl,
          textScale: 1.5,
          home: Scaffold(
            body: AppProductCard(
              layout: layout,
              media: const Text('cover'),
              title: const Text('shirt'),
              status: const Text('available'),
              price: const Text('price'),
              action: const Text('open'),
              options: const Text('XL'),
              onTap: () => taps++,
            ),
          ),
        ),
      );
      expect(
        find.text('cover'),
        layout == ProductCardLayout.images ? findsOneWidget : findsNothing,
      );
      expect(find.text('XL'), findsOneWidget);
      await tester.tap(find.text('shirt'));
      expect(taps, 1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('quick action fits above options within the grid extent', (
    tester,
  ) async {
    const layout = ProductCardLayout.images;
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.rtl,
        textScale: 1.3,
        home: Scaffold(
          body: Builder(
            builder: (context) => SizedBox(
              width: 220,
              height: AppProductCard.extent(
                context,
                layout,
                220,
                quickAction: true,
              ),
              child: const AppProductCard(
                layout: layout,
                uniform: true,
                quickAction: true,
                media: Text('cover'),
                title: Text('shirt'),
                price: Text('price'),
                status: Text('stock'),
                action: Text('add'),
                options: Text('options'),
              ),
            ),
          ),
        ),
      ),
    );
    expect(
      tester.getBottomLeft(find.text('add')).dy,
      lessThan(tester.getTopLeft(find.text('options')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('uniform cards reserve space before options load', (tester) async {
    Widget card(String label, Widget? options) => AppProductCard(
      key: ValueKey(label),
      uniform: true,
      layout: ProductCardLayout.compact,
      title: Text(label),
      price: const Text('price'),
      status: const Text('stock'),
      action: const Text('add'),
      options: options,
    );
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: Row(
            children: [
              Expanded(child: card('A', null)),
              Expanded(child: card('B', const Text('M'))),
            ],
          ),
        ),
      ),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('A'))),
      tester.getSize(find.byKey(const ValueKey('B'))),
    );
    expect(tester.takeException(), isNull);
  });
}
