import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_lookup_picker/app_lookup_picker.dart';
import '../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('multi picker stages changes until Done and discards on Cancel', (
    tester,
  ) async {
    setScreenSize(tester, const Size(400, 800));
    const alpha = 'Alpha';
    const beta = 'Beta';
    const gamma = 'Gamma';
    Set<String>? committed;

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: AppLookupPicker<String>(
            options: const [alpha, beta, gamma],
            selectedItems: const [alpha],
            selectedValues: const {alpha},
            labelKey: CatalogUiKeys.chooseOption,
            optionLabel: (value) => value,
            mode: AppLookupSelectionMode.multiple,
            filterLocally: true,
            onMultiChanged: (values) => committed = values,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    expect(find.text(alpha), findsOneWidget);
    await tester.tap(find.text(beta).last);
    await tester.pumpAndSettle();
    expect(committed, isNull);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(committed, isNull);

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(beta).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(committed, {alpha, beta});
  });

  testWidgets(
    'multi panel closes when its trigger leaves the scroll viewport',
    (tester) async {
      setScreenSize(tester, const Size(1200, 900));
      const scrollKey = Key('picker-scroll');
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Scaffold(
            body: SizedBox(
              height: 300,
              child: SingleChildScrollView(
                key: scrollKey,
                child: Column(
                  children: [
                    const SizedBox(height: 700),
                    AppLookupPicker<String>(
                      options: const ['Alpha', 'Beta'],
                      labelKey: CatalogUiKeys.chooseOption,
                      optionLabel: (value) => value,
                      mode: AppLookupSelectionMode.multiple,
                      onMultiChanged: (_) {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      final scrollable = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(scrollKey),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      scrollable.position.jumpTo(scrollable.position.maxScrollExtent);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      final panel = find.byType(AppLookupMultiPanel<String>);
      final list = find.descendant(of: panel, matching: find.byType(ListView));
      debugPrint('[picker] panelRect=${tester.getRect(panel)}');
      debugPrint('[picker] listRect=${tester.getRect(list)}');
      debugPrint('[picker] alphaRect=${tester.getRect(find.text('Alpha', skipOffstage: false))}');
      debugPrint('[picker] betaRect=${tester.getRect(find.text('Beta', skipOffstage: false))}');
      debugPrint('[picker] alpha(default)=${find.text('Alpha').evaluate().length}');

      expect(find.text('Beta'), findsOneWidget);

      scrollable.position.jumpTo(0);
      await tester.pumpAndSettle();
      expect(find.text('Beta'), findsNothing);
    },
  );

  testWidgets('single picker clear action clears only its selected value', (
    tester,
  ) async {
    setScreenSize(tester, const Size(1200, 900));
    String? selected = 'Alpha';
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: Column(
              children: [
                AppLookupPicker<String>(
                  options: const ['Alpha', 'Beta'],
                  labelKey: CatalogUiKeys.chooseOption,
                  optionLabel: (value) => value,
                  mode: AppLookupSelectionMode.single,
                  value: selected,
                  onChanged: (value) => setState(() => selected = value),
                ),
                const Text('Other form value'),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('Other form value'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear selection'));
    await tester.pumpAndSettle();
    expect(selected, isNull);
    expect(find.text('Other form value'), findsOneWidget);
  });

  testWidgets('selected options stay visible while local search filters', (
    tester,
  ) async {
    setScreenSize(tester, const Size(400, 800));
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: AppLookupPicker<String>(
            options: const ['Alpha', 'Beta', 'Gamma'],
            selectedItems: const ['Alpha'],
            selectedValues: const {'Alpha'},
            labelKey: CatalogUiKeys.chooseOption,
            optionLabel: (value) => value,
            mode: AppLookupSelectionMode.multiple,
            filterLocally: true,
            onMultiChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Gamma');
    await tester.pumpAndSettle();
    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Gamma').last, findsOneWidget);
    expect(find.text('Beta'), findsNothing);
  });
}
