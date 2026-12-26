import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/entity_picker_source_registration.dart';

import '../../../helpers/localized_app.dart';

const _option = AppEntityOption<int>(value: 1, label: 'Alpha');

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  test(
    'named registration resolves the latest source, not a cached copy',
    () async {
      final locator = GetIt.asNewInstance();
      addTearDown(locator.reset);
      var loading = true;
      registerEntityPickerSource<int>(
        locator,
        'currency',
        () => EntityPickerSource<int>(
          options: const [_option],
          isLoading: loading,
        ),
      );
      expect(
        resolveEntityPickerSource<int>(locator, 'currency').isLoading,
        isTrue,
      );
      loading = false;
      expect(
        resolveEntityPickerSource<int>(locator, 'currency').isLoading,
        isFalse,
      );
    },
  );

  testWidgets(
    'legacy callers share source forwarding without changing options',
    (tester) async {
      final query = <String>[];
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: CoreEntityPickerField<int>(
              options: const [_option],
              selected: const [1],
              enabled: false,
              onSearchChanged: query.add,
              onChanged: (_) {},
            ),
          ),
        ),
      );
      final picker = tester.widget<AppEntityPicker<int>>(
        find.byType(AppEntityPicker<int>),
      );
      expect(picker.options, const [_option]);
      expect(picker.selected, const [1]);
      expect(picker.enabled, isFalse);
      picker.onSearchChanged!('alpha');
      expect(query, ['alpha']);
    },
  );

  testWidgets(
    'a bounded source shows secondary text and opens in its selected sort',
    (tester) async {
      setScreenSize(tester, const Size(900, 900));
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: CoreEntityPickerField<int>.fromSource(
              label: 'Account',
              source: EntityPickerSource<int>(
                options: const [
                  AppEntityOption(value: 2, label: 'Zebra', subtitle: 'USD'),
                  AppEntityOption(value: 1, label: 'Alpha', subtitle: 'EUR'),
                ],
                sorts: [
                  AppEntitySort(
                    id: 'name',
                    label: 'Name',
                    compare: (a, b) => a.label.compareTo(b.label),
                  ),
                ],
                initialLocalSortId: 'name',
              ),
              onChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.tap(
        find
            .descendant(
              of: find.byType(AppEntityPicker<int>),
              matching: find.byType(InkWell),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('USD'), findsOneWidget);
      expect(find.text('EUR'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Alpha')).dy,
        lessThan(tester.getTopLeft(find.text('Zebra')).dy),
      );
    },
  );

  test('branch, status and currency filters use normal query identifiers', () {
    const branch = AppEntityFilter<int>(
      id: 'branch',
      label: 'Branch',
      values: [],
    );
    const status = AppEntityFilter<int>(
      id: 'status',
      label: 'Status',
      values: [],
    );
    const currency = AppEntityFilter<int>(
      id: 'currency',
      label: 'Currency',
      values: [],
    );
    const source = EntityPickerSource<int>(
      options: [_option],
      branchFilter: branch,
      statusFilter: status,
      currencyFilter: currency,
      filters: [branch],
    );
    expect(source.resolvedFilters!.map((filter) => filter.id), [
      'branch',
      'status',
      'currency',
    ]);
  });

  for (final width in [360.0, 800.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      testWidgets('source states and permission at $width $direction', (
        tester,
      ) async {
        setScreenSize(tester, Size(width, 800));
        var selected = <int>[];
        var retried = false;
        var paged = false;
        var searched = '';
        Future<void> render(EntityPickerSource<int> source) async {
          await tester.pumpWidget(
            buildTestApp(
              direction: direction,
              home: Scaffold(
                body: CoreEntityPickerField<int>.fromSource(
                  source: source,
                  label: 'Currency',
                  defaultValues: const [1],
                  selected: selected,
                  onChanged: (values) => selected = values,
                ),
              ),
            ),
          );
          await tester.pump();
        }

        AppEntityPicker<int> picker() => tester.widget<AppEntityPicker<int>>(
          find.byType(AppEntityPicker<int>),
        );

        await render(
          EntityPickerSource<int>(
            options: const [],
            isLoading: true,
            onSearchChanged: (value) => searched = value,
          ),
        );
        expect(picker().isLoading, isTrue);
        picker().onSearchChanged!('alpha');
        expect(searched, 'alpha');

        await render(
          EntityPickerSource<int>(
            options: const [],
            loadError: 'Read failed',
            onRetry: () => retried = true,
          ),
        );
        expect(picker().loadError, 'Read failed');
        picker().onRetry!();
        expect(retried, isTrue);

        await render(const EntityPickerSource<int>(options: []));
        expect(picker().options, isEmpty);
        expect(picker().isLoading, isFalse);

        await render(
          EntityPickerSource<int>(
            options: const [_option],
            hasMore: true,
            onLoadMore: () => paged = true,
            canQuickAdd: false,
          ),
        );
        expect(picker().options.single, _option);
        expect(picker().canQuickAdd, isFalse);
        picker().onLoadMore!();
        expect(paged, isTrue);

        await render(
          const EntityPickerSource<int>(options: [_option], canRead: false),
        );
        expect(picker().enabled, isFalse);
        expect(picker().options, isEmpty);
        expect(picker().selected, isNull);
        expect(picker().defaultValues, isNull);
        expect(picker().canQuickAdd, isFalse);
        expect(picker().onSearchChanged, isNull);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
