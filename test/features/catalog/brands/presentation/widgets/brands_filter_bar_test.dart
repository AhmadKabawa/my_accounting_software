import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/entity/brand_list_query.dart';
import 'package:accounting_software/app/features/catalog/brands/presentation/localization/brands_keys.dart';
import 'package:accounting_software/app/features/catalog/brands/presentation/widgets/brands_filter_bar.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('search and panel status callbacks stay connected to the query', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var search = '';
    var status = BrandStatusFilter.all;

    await tester.pumpWidget(
      buildTestApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: BrandsFilterBar(
              query: BrandListQuery(search: search, status: status),
              onSearchChanged: (value) => setState(() => search = value),
              onStatusChanged: (value) => setState(() => status = value),
              onClearAll: () {},
              onSort: (_, _) {},
            ),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField).first, 'north');
    await tester.pump();
    expect(search, 'north');

    Future<void> chooseStatus(String label, BrandStatusFilter expected) async {
      await tester.tap(find.text('Filters'));
      await tester.pumpAndSettle();
      final field = find.descendant(
        of: find.byType(CoreEntityPickerField<BrandStatusFilter>),
        matching: find.byType(InkWell),
      );
      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(status, expected);
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
    }

    await chooseStatus('Inactive', BrandStatusFilter.inactive);
    await chooseStatus('Active', BrandStatusFilter.active);
    await chooseStatus('All statuses', BrandStatusFilter.all);
    expect(tester.takeException(), isNull);
  });

  testWidgets('active search and status are represented as removable chips', (
    tester,
  ) async {
    var searchCleared = false;
    var statusCleared = false;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: BrandsFilterBar(
            query: const BrandListQuery(
              search: 'north',
              status: BrandStatusFilter.active,
            ),
            onSearchChanged: (value) => searchCleared = value.isEmpty,
            onStatusChanged: (value) =>
                statusCleared = value == BrandStatusFilter.all,
            onClearAll: () {},
            onSort: (_, _) {},
          ),
        ),
      ),
    );

    expect(find.text('Search by brand or slug: north'), findsOneWidget);
    expect(find.text('Status: Active'), findsOneWidget);
    expect(find.byType(AppBadge), findsNWidgets(2));
    await tester.tap(
      find.descendant(
        of: find.byType(AppBadge).first,
        matching: find.byType(InkWell),
      ),
    );
    expect(searchCleared, isTrue);
    await tester.tap(
      find.descendant(
        of: find.byType(AppBadge).last,
        matching: find.byType(InkWell),
      ),
    );
    expect(statusCleared, isTrue);
  });

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final locale in [const Locale('en'), const Locale('ar')]) {
      for (final dark in [false, true]) {
        testWidgets(
          'status picker renders at $width, ${locale.languageCode}, dark=$dark',
          (tester) async {
            useTranslations(locale);
            setScreenSize(tester, Size(width, 900));
            await tester.pumpWidget(
              buildTestApp(
                locale: locale,
                direction: locale.languageCode == 'ar'
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                theme: dark ? AppTheme.dark() : AppTheme.light(),
                home: Scaffold(
                  body: BrandsFilterBar(
                    query: const BrandListQuery(),
                    onSearchChanged: (_) {},
                    onStatusChanged: (_) {},
                    onClearAll: () {},
                    onSort: (_, _) {},
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();

            final context = tester.element(find.byType(BrandsFilterBar));
            final filterLabel = CatalogUiKeys.filters.tr(context: context);
            await tester.tap(find.text(filterLabel));
            await tester.pumpAndSettle();

            final picker = find.byType(
              CoreEntityPickerField<BrandStatusFilter>,
            );
            expect(picker, findsOneWidget);

            final trigger = find.descendant(
              of: picker,
              matching: find.byType(InkWell),
            );
            expect(trigger, findsOneWidget);
            await tester.tap(trigger);
            await tester.pumpAndSettle();

            for (final key in [
              BrandsKeys.allStatuses,
              BrandsKeys.active,
              BrandsKeys.inactive,
            ]) {
              final option = find.text(key.tr(context: context));
              expect(option, findsWidgets);
              final rect = tester.getRect(option.last);
              expect(rect.left, greaterThanOrEqualTo(0));
              expect(rect.right, lessThanOrEqualTo(width));
              expect(rect.top, greaterThanOrEqualTo(0));
              expect(rect.bottom, lessThanOrEqualTo(900));
            }
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

}
