import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/catalog_lookup_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/data/repositories/catalog_lookup_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_single_picker_field.dart';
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

  testWidgets('shows selectedName fallback and resolves selected lookup', (
    tester,
  ) async {
    setScreenSize(tester, const Size(600, 900));
    final api = FakeCatalogApiClient()
      ..totalCount = 1
      ..rows = [
        {'id': 8, 'name': 'Resolved brand', 'slug': 'resolved'},
      ];
    final cubit = _cubit(api);
    addTearDown(cubit.close);

    String? selectedName;
    CatalogLookup? changed;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: LookupSinglePickerField(
            spec: LookupFieldSpecs.brand.copyWith(clearQuickAddLabelKey: true),
            cubit: cubit,
            selectedId: 7,
            selectedName: 'Persisted brand',
            onChanged: (value) {
              changed = value;
              selectedName = value?.name;
            },
          ),
        ),
      ),
    );

    expect(find.text('Persisted brand'), findsOneWidget);
    await cubit.load();
    await tester.pumpAndSettle();

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    expect(find.text('Resolved brand'), findsOneWidget);
    await tester.tap(find.text('Resolved brand').last);
    await tester.pumpAndSettle();

    expect(
      changed,
      const CatalogLookup(id: 8, name: 'Resolved brand', code: 'resolved'),
    );
    expect(selectedName, 'Resolved brand');
  });

  testWidgets('empty selection is converted to null', (tester) async {
    setScreenSize(tester, const Size(600, 900));
    final api = FakeCatalogApiClient()
      ..rows = [
        {'id': 7, 'name': 'Before', 'slug': 'before'},
      ];
    final cubit = _cubit(api);
    addTearDown(cubit.close);
    await cubit.load();
    CatalogLookup? changed = const CatalogLookup(id: 7, name: 'Before');

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: LookupSinglePickerField(
            spec: LookupFieldSpecs.brand.copyWith(clearQuickAddLabelKey: true),
            cubit: cubit,
            selectedId: 7,
            selectedName: 'Before',
            onChanged: (value) => changed = value,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(AppIconButton).first);
    await tester.pumpAndSettle();
    expect(changed, isNull);
  });
}
