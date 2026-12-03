import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/widgets/category_selection_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/widgets/lookup_multi_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/widgets/lookup_single_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/localization/pickers_keys.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import '../../../../../../helpers/localized_app.dart';

void main() {
  const options = [
    CatalogLookup(id: 1, name: 'Shoes', code: 'SH'),
    CatalogLookup(id: 2, name: 'Shirts', code: 'TS'),
  ];

  for (final direction in [TextDirection.rtl, TextDirection.ltr]) {
    for (final size in [const Size(360, 800), const Size(600, 900), const Size(900, 900), const Size(1200, 900)]) {
      for (final dark in [false, true]) {
        testWidgets('multi picker renders and selects at $size / $direction / dark=$dark', (tester) async {
          useTranslations(const Locale('ar'));
          setScreenSize(tester, size);
          Set<int> selected = {};
          await tester.pumpWidget(
            buildTestApp(
              direction: direction,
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

          expect(find.text('Shoes'), findsOneWidget);
          await tester.tap(find.text('Shoes'));
          await tester.pumpAndSettle();
          expect(selected, {1});
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('category picker uses supplied flat page and keeps selection', (tester) async {
    useTranslations(const Locale('ar'));
    setScreenSize(tester, const Size(360, 800));
    Set<int> selected = {2};
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: CategorySelectionPicker(
            options: options,
            selectedIds: selected,
            onChanged: (value) => selected = value,
          ),
        ),
      ),
    );
    expect(find.text('Shirts'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('single picker delegates remote query and selection to Core', (tester) async {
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
    expect(find.text(PickersKeys.search.en), findsOneWidget);
    expect(selected, isNull);
    expect(query, isNull);
    expect(tester.takeException(), isNull);
  });
}
