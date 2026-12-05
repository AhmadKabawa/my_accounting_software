import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/localization/pickers_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/widgets/category_selection_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/widgets/lookup_filter_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/widgets/lookup_multi_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/widgets/lookup_single_picker.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  const options = [
    CatalogLookup(id: 1, name: 'Shoes', code: 'SH'),
    CatalogLookup(id: 2, name: 'Shirts', code: 'TS'),
  ];

  for (final direction in [TextDirection.rtl, TextDirection.ltr]) {
    for (final size in [
      const Size(360, 800),
      const Size(600, 900),
      const Size(900, 900),
      const Size(1200, 900),
    ]) {
      for (final dark in [false, true]) {
        testWidgets(
          'multi picker renders and selects at $size / $direction / dark=$dark',
          (tester) async {
            useTranslations(const Locale('en'));
            setScreenSize(tester, size);
            Set<int> selected = {};
            await tester.pumpWidget(
              buildTestApp(
                direction: direction,
                locale: const Locale('en'),
                theme: dark ? AppTheme.dark() : AppTheme.light(),
                home: Scaffold(
                  body: LookupMultiPicker(
                    options: options,
                    selectedIds: selected,
                    onChanged: (value) => selected = value,
                  ),
                ),
              ),
            );

            await tester.tap(find.byType(InkWell).first);
            await tester.pumpAndSettle();
            expect(find.text('Shoes'), findsOneWidget);
            await tester.tap(find.text('Shoes'));
            await tester.pumpAndSettle();
            expect(selected, isEmpty);
            await tester.tap(find.text('Done'));
            await tester.pumpAndSettle();
            expect(selected, {1});
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  testWidgets('category picker keeps selected items and primary selection', (
    tester,
  ) async {
    useTranslations(const Locale('ar'));
    setScreenSize(tester, const Size(360, 800));
    Set<int> selected = {2};
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: CategorySelectionPicker(
            options: options,
            selectedIds: selected,
            selectedItems: const [
              CatalogLookup(id: 2, name: 'Shirts', code: 'TS'),
            ],
            onChanged: (value) => selected = value,
            primaryId: 2,
            onPrimaryChanged: (_) {},
            onQueryChanged: (_) {},
          ),
        ),
      ),
    );
    expect(find.text('Shirts'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('active and parent filters are removable and remotely searched', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    setScreenSize(tester, const Size(600, 900));
    var activeOnly = true;
    String? parentQuery;
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        locale: const Locale('en'),
        home: Scaffold(
          body: LookupFilterBar(
            activeOnly: activeOnly,
            onActiveOnlyChanged: (value) => activeOnly = value,
            parentOptions: options,
            onParentChanged: (_) {},
            onParentQueryChanged: (value) => parentQuery = value,
          ),
        ),
      ),
    );
    expect(find.text('Active only'), findsOneWidget);
    await tester.tap(find.text('Active only'));
    await tester.pumpAndSettle();
    expect(activeOnly, isFalse);
    await tester.tap(find.byType(TextFormField));
    await tester.enterText(find.byType(TextFormField), 'Shoes');
    await tester.pump(const Duration(milliseconds: 350));
    expect(parentQuery, 'Shoes');
    expect(tester.takeException(), isNull);
  });

  testWidgets('single picker delegates remote query to Core keyboard search', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    setScreenSize(tester, const Size(600, 900));
    String? query;
    CatalogLookup? selected;
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        locale: const Locale('en'),
        home: Scaffold(
          body: LookupSinglePicker(
            options: options,
            value: null,
            onChanged: (value) => selected = value,
            onQueryChanged: (value) => query = value,
            loading: false,
          ),
        ),
      ),
    );
    // Core renders the label and the focused field with the same text.
    expect(find.text(PickersKeys.search.en), findsWidgets);
    expect(selected, isNull);
    await tester.tap(find.byType(TextFormField));
    await tester.enterText(find.byType(TextFormField), 'Shoes');
    await tester.pump(const Duration(milliseconds: 350));
    expect(query, 'Shoes');
    expect(tester.takeException(), isNull);
  });
}
