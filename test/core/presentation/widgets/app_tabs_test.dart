import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';

import '../../../helpers/localized_app.dart';

void main() {
  testWidgets('AppTabs displays an optional save-state label beside a tab', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    await tester.pumpWidget(
      buildTestApp(
        locale: const Locale('en'),
        home: Scaffold(
          body: AppTabs(
            tabs: [
              AppTab(
                label: ProductTypesKeys.attributes,
                statusLabel: SalesUnitsKeys.tabStatusImmediateSaved,
                child: const Text('Content'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Saved immediately'), findsOneWidget);
    expect(find.text('Content'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AppTabs scrolls, lazily mounts tabs and retains visited state', (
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
                    child: const _CounterTab(),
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
    expect(find.text('Counter: 0'), findsOneWidget);
    expect(find.text('Care content'), findsNothing);
    expect(tester.takeException(), isNull);

    final attributesTab = find.byType(Tab).at(1);
    await tester.ensureVisible(attributesTab);
    await tester.pumpAndSettle();
    await tester.tap(attributesTab);
    await tester.pumpAndSettle();

    expect(selected, 1);
    expect(find.text('Attribute content'), findsOneWidget);
    final sizeGroupsTab = find.byType(Tab).at(0);
    await tester.ensureVisible(sizeGroupsTab);
    await tester.pumpAndSettle();
    await tester.tap(sizeGroupsTab);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Increment'));
    await tester.pumpAndSettle();
    final attributesTabAgain = find.byType(Tab).at(1);
    await tester.ensureVisible(attributesTabAgain);
    await tester.pumpAndSettle();
    await tester.tap(attributesTabAgain);
    await tester.pumpAndSettle();
    final sizeGroupsTabAgain = find.byType(Tab).at(0);
    await tester.ensureVisible(sizeGroupsTabAgain);
    await tester.pumpAndSettle();
    await tester.tap(sizeGroupsTabAgain);
    await tester.pumpAndSettle();
    expect(find.text('Counter: 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _CounterTab extends StatefulWidget {
  const _CounterTab();

  @override
  State<_CounterTab> createState() => _CounterTabState();
}

class _CounterTabState extends State<_CounterTab> {
  int _count = 0;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('Counter: $_count'),
      ElevatedButton(
        onPressed: () => setState(() => _count++),
        child: const Text('Increment'),
      ),
    ],
  );
}
