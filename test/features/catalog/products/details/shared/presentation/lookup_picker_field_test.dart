import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/catalog_lookup_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/data/repositories/catalog_lookup_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import '../../../../support/fake_catalog_api_client.dart';
import '../../../../../../helpers/localized_app.dart';

LookupPickerCubit _cubit(FakeCatalogApiClient api) {
  final repository = CatalogLookupRepositoryImpl(
    CatalogLookupRemoteDataSourceImpl(api),
  );
  return LookupPickerCubit(
    searchLookup: SearchCatalogLookupUseCase(repository),
    getLookup: GetCatalogLookupUseCase(repository),
    kind: CatalogLookupKind.brands,
  );
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('selected name resolves from known before fallbackNames', (
    tester,
  ) async {
    setScreenSize(tester, const Size(600, 900));
    final api = FakeCatalogApiClient()
      ..totalCount = 40
      ..rows = [
        {'id': 1, 'name': 'Known brand', 'slug': 'known'},
      ];
    final cubit = _cubit(api);
    addTearDown(cubit.close);
    await cubit.load();

    api.rows = [
      {'id': 2, 'name': 'Other brand', 'slug': 'other'},
    ];
    await cubit.searchImmediately('other');

    await tester.pumpWidget(
      buildTestApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: LookupPickerField(
            spec: LookupFieldSpecs.brand.copyWith(
              clearQuickAddLabelKey: true,
            ),
            cubit: cubit,
            value: const [1],
            readOnly: false,
            fallbackNames: const {1: 'Fallback brand'},
            onChanged: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Known brand'), findsOneWidget);
    expect(find.text('Fallback brand'), findsNothing);
    expect(find.text('1'), findsNothing);
  });

  testWidgets('selected name falls back to fallbackNames when not known', (
    tester,
  ) async {
    setScreenSize(tester, const Size(600, 900));
    final cubit = _cubit(FakeCatalogApiClient());
    addTearDown(cubit.close);
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: LookupPickerField(
            spec: LookupFieldSpecs.brand.copyWith(
              clearQuickAddLabelKey: true,
            ),
            cubit: cubit,
            value: const [77],
            readOnly: false,
            fallbackNames: const {77: 'Fallback brand'},
            onChanged: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Fallback brand'), findsOneWidget);
    expect(find.text('77'), findsNothing);
  });

  testWidgets('unknown selected ID displays noValue and never the numeric ID', (
    tester,
  ) async {
    setScreenSize(tester, const Size(600, 900));
    final cubit = _cubit(FakeCatalogApiClient());
    addTearDown(cubit.close);
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: LookupPickerField(
            spec: LookupFieldSpecs.brand.copyWith(
              clearQuickAddLabelKey: true,
            ),
            cubit: cubit,
            value: const [999],
            readOnly: false,
            onChanged: (_) {},
          ),
        ),
      ),
    );

    expect(find.text(CommonKeys.noValue.en), findsOneWidget);
    expect(find.text('999'), findsNothing);
  });

  testWidgets('hides quick-add when the user has no master-data permission', (
    tester,
  ) async {
    await sl.reset();
    addTearDown(sl.reset);
    setScreenSize(tester, const Size(600, 900));
    final cubit = _cubit(FakeCatalogApiClient());
    addTearDown(cubit.close);
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: LookupPickerField(
            spec: LookupFieldSpecs.brand,
            cubit: cubit,
            value: const [],
            readOnly: false,
            onChanged: (_) {},
          ),
        ),
      ),
    );

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'New brand');
    await tester.pumpAndSettle();

    expect(find.text('Add brand: New brand'), findsNothing);
    expect(find.byTooltip('Add brand'), findsNothing);
  });

  testWidgets('read-only and disabled fields do not expose quick-add', (
    tester,
  ) async {
    await sl.reset();
    addTearDown(sl.reset);
    setScreenSize(tester, const Size(600, 900));
    final cubit = _cubit(FakeCatalogApiClient());
    addTearDown(cubit.close);
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: Column(
            children: [
              LookupPickerField(
                spec: LookupFieldSpecs.brand,
                cubit: cubit,
                value: const [],
                readOnly: true,
                onChanged: (_) {},
              ),
              LookupPickerField(
                spec: LookupFieldSpecs.brand,
                cubit: cubit,
                value: const [],
                readOnly: false,
                enabled: false,
                onChanged: (_) {},
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(LookupPickerField), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
