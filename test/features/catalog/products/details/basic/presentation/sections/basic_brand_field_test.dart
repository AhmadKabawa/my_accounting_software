import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_contract.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_models.dart';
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
  _LookupRepository({this.serverItems = const []});

  final List<CatalogLookup> serverItems;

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
      items: serverItems.take(query.pageSize).toList(),
      totalCount: serverItems.length,
      page: query.page,
      pageSize: query.pageSize,
    ),
  );
}

class _QuickCreate implements QuickCreateContract {
  _QuickCreate({this.pending});

  final Completer<Either<Failure, QuickCreateResult>>? pending;

  @override
  Future<Either<Failure, QuickCreateResult>> create(
    QuickCreateDraft draft,
  ) async {
    if (pending != null) return await pending!.future;
    return Right(QuickCreateResult(id: 44, name: draft.name, code: draft.code));
  }
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  BasicLookupCubit createCubit({
    CatalogLookupKind kind = CatalogLookupKind.brands,
    QuickCreateContract? quickCreate,
    List<CatalogLookup> serverItems = const [],
  }) {
    final repository = _LookupRepository(serverItems: serverItems);
    return BasicLookupCubit(
      kind: kind,
      getLookup: GetCatalogLookupUseCase(repository),
      searchLookup: SearchCatalogLookupUseCase(repository),
      quickCreateContract: quickCreate,
    );
  }

  Future<AppEntityPicker<int>> pumpField(
    WidgetTester tester, {
    required BasicLookupCubit cubit,
    required bool canQuickAdd,
    bool readOnly = false,
    int? selectedId,
    String? selectedName,
    ValueChanged<CatalogLookup?>? onChanged,
  }) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: BasicBrandField(
            cubit: cubit,
            selectedId: selectedId,
            selectedName: selectedName,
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

  testWidgets(
    'shows quick-add only when permission and contract are available',
    (tester) async {
      final cubit = createCubit(quickCreate: _QuickCreate());
      addTearDown(cubit.close);
      final enabled = await pumpField(tester, cubit: cubit, canQuickAdd: true);
      expect(enabled.canQuickAdd, isTrue);
      expect(enabled.quickAdd, isNotNull);
      expect(enabled.filters, hasLength(1));
      expect(enabled.sorts, hasLength(2));

      final disabled = await pumpField(
        tester,
        cubit: cubit,
        canQuickAdd: true,
        readOnly: true,
      );
      expect(disabled.canQuickAdd, isFalse);
      expect(disabled.quickAdd, isNull);
    },
  );

  testWidgets('quick-created brand is inserted and remains selectable', (
    tester,
  ) async {
    final cubit = createCubit(quickCreate: _QuickCreate());
    addTearDown(cubit.close);
    CatalogLookup? changed;
    final picker = await pumpField(
      tester,
      cubit: cubit,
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
    expect(
      cubit.state.items,
      contains(const CatalogLookup(id: 44, name: 'Acme')),
    );
    expect(changed, isNull);

    // A callback captured before insertion must resolve from the latest Cubit state.
    picker.onChanged([option!.value]);
    expect(changed, const CatalogLookup(id: 44, name: 'Acme'));
  });

  test(
    'created brand outside the first 100 server results is retained',
    () async {
      final initial = List.generate(
        100,
        (index) => CatalogLookup(id: index + 1, name: 'Brand $index'),
      );
      final cubit = createCubit(serverItems: initial);
      addTearDown(cubit.close);

      await cubit.load();
      expect(cubit.state.items, hasLength(100));

      cubit.insertCreated(const CatalogLookup(id: 999, name: 'New Brand'));

      expect(cubit.state.items, hasLength(101));
      expect(cubit.state.items.where((item) => item.id == 999), hasLength(1));
    },
  );

  test(
    'created unit is retained in a non-paginated cache before first load',
    () async {
      final cubit = createCubit(kind: CatalogLookupKind.units);
      addTearDown(cubit.close);

      cubit.insertCreated(const CatalogLookup(id: 77, name: 'New Unit'));
      expect(
        cubit.state.items,
        contains(const CatalogLookup(id: 77, name: 'New Unit')),
      );
      await cubit.load();

      expect(
        cubit.state.items,
        contains(const CatalogLookup(id: 77, name: 'New Unit')),
      );
    },
  );

  testWidgets(
    'rebuilding the field while quick-create saves preserves selection',
    (tester) async {
      final pending = Completer<Either<Failure, QuickCreateResult>>();
      final cubit = createCubit(quickCreate: _QuickCreate(pending: pending));
      addTearDown(cubit.close);
      CatalogLookup? changed;
      final picker = await pumpField(
        tester,
        cubit: cubit,
        canQuickAdd: true,
        selectedId: 5,
        selectedName: 'Existing',
        onChanged: (value) => changed = value,
      );
      final context = tester.element(find.byType(AppEntityPicker<int>));
      final addFuture = picker.quickAdd!.onAdd(context, 'New Brand');

      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pump();

      cubit.insertCreated(
        const CatalogLookup(id: 6, name: 'Concurrent update'),
      );
      await tester.pump();

      final rebuilt = tester.widget<AppEntityPicker<int>>(
        find.byType(AppEntityPicker<int>),
      );
      expect(rebuilt.selected, [5]);
      rebuilt.onChanged([5]);
      expect(changed, const CatalogLookup(id: 5, name: 'Existing'));

      pending.complete(
        const Right(QuickCreateResult(id: 44, name: 'New Brand')),
      );
      await tester.pumpAndSettle();
      expect((await addFuture)?.value, 44);
      expect(
        cubit.state.items,
        contains(const CatalogLookup(id: 44, name: 'New Brand')),
      );
    },
  );

  testWidgets('brand list scrolls to items beyond the first viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final items = List.generate(
      100,
      (index) => CatalogLookup(id: index + 1, name: 'Brand $index'),
    );
    final cubit = createCubit(serverItems: items);
    addTearDown(cubit.close);
    await cubit.load();
    await pumpField(tester, cubit: cubit, canQuickAdd: false);

    await tester.tap(
      find.descendant(
        of: find.byType(AppEntityPicker<int>),
        matching: find.byType(InkWell),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ListView), findsOneWidget);

    await tester.fling(find.byType(ListView), const Offset(0, -2400), 5000);
    await tester.pumpAndSettle();

    expect(find.text('Brand 99'), findsOneWidget);
  });

  testWidgets('open picker adapts from phone to desktop when resized', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final cubit = createCubit(
      serverItems: const [CatalogLookup(id: 1, name: 'Brand One')],
    );
    addTearDown(cubit.close);
    await cubit.load();
    await pumpField(tester, cubit: cubit, canQuickAdd: false);

    await tester.tap(find.byType(AppEntityPicker<int>));
    await tester.pumpAndSettle();
    final panel = find.byKey(
      const ValueKey<String>('app-entity-picker-panel'),
    );
    expect(panel, findsOneWidget);
    expect(tester.getSize(panel).width, closeTo(390, 1));

    tester.view.physicalSize = const Size(1366, 900);
    await tester.pumpAndSettle();
    expect(panel, findsOneWidget);
    expect(tester.getSize(panel).width, lessThan(800));

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(tester.getSize(panel).width, closeTo(390, 1));
    expect(find.byTooltip('Close'), findsOneWidget);

    tester.view.physicalSize = const Size(1366, 900);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(panel, findsNothing);
  });
}
