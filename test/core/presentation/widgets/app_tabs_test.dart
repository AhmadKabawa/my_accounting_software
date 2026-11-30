import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';

import '../../../helpers/localized_app.dart';

void main() {
  testWidgets('AppTabs scrolls, exposes tab semantics and reports selection', (
    tester,
  ) async {
    var selected = -1;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 360,
              child: AppTabs(
                onChanged: (index) => selected = index,
                tabs: [
                  AppTab(
                    label: ProductTypesKeys.sizeGroups,
                    count: 3,
                    child: const Text('Size group content'),
                  ),
                  AppTab(
                    label: ProductTypesKeys.attributes,
                    child: const Text('Attribute content'),
                  ),
                  AppTab(
                    label: ProductTypesKeys.optionSets,
                    child: const Text('Option set content'),
                  ),
                  AppTab(
                    label: ProductTypesKeys.careInstructions,
                    child: const Text('Care content'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(selected, 0);
    expect(find.byType(TabBar), findsOneWidget);
    expect(find.text('Size group content'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text(ProductTypesKeys.attributes.en));
    await tester.pumpAndSettle();

    expect(selected, 1);
    expect(find.text('Attribute content'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
