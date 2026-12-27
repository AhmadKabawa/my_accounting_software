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
}
