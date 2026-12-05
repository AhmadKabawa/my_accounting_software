import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_contract.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_models.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_resolver.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/basic_lookup_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_brand_field.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_page.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/catalog_lookup_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import '../../../../../../../helpers/localized_app.dart';

class _LookupRepository implements CatalogLookupRepository {
  @override
  Future<Either<Failure, List<CatalogLookup>>> getLookup(
    CatalogLookupKind kind,
  ) async => const Right([]);

  @override
  Future<Either<Failure, LookupPage>> searchLookup(
    CatalogLookupKind kind,
    LookupQuery query,
  ) async => Right(
    LookupPage(
      items: const [],
      totalCount: 0,
      page: query.page,
      pageSize: query.pageSize,
    ),
  );
}

class _QuickCreate implements QuickCreateContract {
  @override
  Future<Either<Failure, QuickCreateResult>> create(
    QuickCreateDraft draft,
  ) async =>
      Right(QuickCreateResult(id: 44, name: draft.name, code: draft.code));
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));
  tearDown(() async => sl.reset());

  BasicLookupCubit createCubit() {
    final repository = _LookupRepository();
    return BasicLookupCubit(
      kind: CatalogLookupKind.brands,
      getLookup: GetCatalogLookupUseCase(repository),
      searchLookup: SearchCatalogLookupUseCase(repository),
    );
  }

  Future<AppEntityPicker<int>> pumpField(
    WidgetTester tester, {
    required bool canQuickAdd,
    bool readOnly = false,
    ValueChanged<CatalogLookup?>? onChanged,
  }) async {
    final cubit = createCubit();
    addTearDown(cubit.close);
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: BasicBrandField(
            cubit: cubit,
            selectedId: null,
            selectedName: null,
            readOnly: readOnly,
            canQuickAdd: canQuickAdd,
            onChanged: onChanged ?? (_) {},
          ),
        ),
      ),
    );
    return tester.widget<AppEntityPicker<int>>(
      find.byType(AppEntityPicker<int>),
    );
  }

  testWidgets('shows quick-add only when permission is available', (
    tester,
  ) async {
    final enabled = await pumpField(tester, canQuickAdd: true);
    expect(enabled.canQuickAdd, isTrue);
    expect(enabled.quickAdd, isNotNull);

    final disabled = await pumpField(tester, canQuickAdd: true, readOnly: true);
    expect(disabled.canQuickAdd, isFalse);
    expect(disabled.quickAdd, isNull);
  });

  testWidgets(
    'quick-add returns a selectable option without mutating the host field',
    (tester) async {
      final resolver = QuickCreateResolver()..register('brand', _QuickCreate());
      sl.registerSingleton<QuickCreateResolver>(resolver);
      CatalogLookup? changed;
      final picker = await pumpField(
        tester,
        canQuickAdd: true,
        onChanged: (value) => changed = value,
      );
      final context = tester.element(find.byType(AppEntityPicker<int>));

      final addFuture = picker.quickAdd!.onAdd(context, 'Acme');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final option = await addFuture;

      expect(option?.value, 44);
      expect(changed, isNull);

      picker.onChanged([option!.value]);
      expect(changed, const CatalogLookup(id: 44, name: 'Acme'));
    },
  );
}
