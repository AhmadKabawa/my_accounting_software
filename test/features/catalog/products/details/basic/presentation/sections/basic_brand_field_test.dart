import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/quick_create_permissions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_categories_field.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_single_picker_field.dart';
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
    CatalogLookupKind kind, {
    bool activeOnly = true,
  }) async => Right(serverItems);

  @override
  Future<Either<Failure, CatalogLookup?>> getLookupById(
    CatalogLookupKind kind,
    int id,
  ) async {
    for (final item in serverItems) {
      if (item.id == id) return Right(item);
    }
    return const Right(null);
  }

  @override
  Future<Either<Failure, LookupPage>> searchLookup(
    CatalogLookupKind kind,
    LookupQuery query,
  ) async => Right(
    LookupPage(
      items: serverItems
          .skip((query.page - 1) * query.pageSize)
          .take(query.pageSize)
          .toList(),
      totalCount: serverItems.length,
      page: query.page,
      pageSize: query.pageSize,
    ),
  );
}

class _UnusedAccessRepository implements AccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() =>
      throw UnimplementedError();
}

class _TestAccessCubit extends AccessCubit {
  _TestAccessCubit(this.granted)
    : super(getMyAccess: GetMyAccessUseCase(_UnusedAccessRepository()));

  final bool granted;

  @override
  bool can(Permission permission) => granted;
}

class _Launcher implements QuickCreateLauncher {
  const _Launcher({this.id = 44, this.pending, this.onLaunch});

  final int? id;
  final Completer<int?>? pending;
  final ValueChanged<String?>? onLaunch;

  @override
  Future<int?> launch(QuickCreateKind kind, {String? initialName}) async {
    onLaunch?.call(initialName);
    return pending == null ? id : await pending!.future;
  }
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  setUp(() async {
    await sl.reset();
    sl.registerSingleton<AccessCubit>(_TestAccessCubit(true));
  });
  tearDown(() async => sl.reset());

  LookupPickerCubit createCubit({
    CatalogLookupKind kind = CatalogLookupKind.brands,
    List<CatalogLookup> serverItems = const [],
  }) {
    final repository = _LookupRepository(serverItems: serverItems);
    return LookupPickerCubit(
      kind: kind,
      searchLookup: SearchCatalogLookupUseCase(repository),
      getLookup: GetCatalogLookupUseCase(repository),
    );
  }

  Future<AppEntityPicker<int>> pumpField(
    WidgetTester tester, {
    required LookupPickerCubit cubit,
    bool readOnly = false,
    int? selectedId,
    String? selectedName,
    ValueChanged<CatalogLookup?>? onChanged,
  }) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: LookupSinglePickerField(
            spec: LookupFieldSpecs.brand,
            cubit: cubit,
            selectedId: selectedId,
            selectedName: selectedName,
            readOnly: readOnly,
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
      sl.registerSingleton<QuickCreateLauncher>(const _Launcher());
      final cubit = createCubit();
      addTearDown(cubit.close);
      final enabled = await pumpField(tester, cubit: cubit);
      expect(enabled.canQuickAdd, isTrue);
      expect(enabled.quickAdd, isNotNull);
      expect(enabled.filters, hasLength(1));
      expect(enabled.sorts, hasLength(2));

      await sl.reset();
      sl.registerSingleton<AccessCubit>(_TestAccessCubit(false));
      sl.registerSingleton<QuickCreateLauncher>(const _Launcher());
      final denied = await pumpField(tester, cubit: cubit);
      expect(denied.canQuickAdd, isFalse);
      expect(denied.quickAdd, isNull);

      final disabled = await pumpField(tester, cubit: cubit, readOnly: true);
      expect(disabled.canQuickAdd, isFalse);
      expect(disabled.quickAdd, isNull);
    },
  );

  testWidgets('quick-created brand is inserted and remains selectable', (
    tester,
  ) async {
    sl.registerSingleton<QuickCreateLauncher>(const _Launcher());
    final cubit = createCubit(
      serverItems: const [CatalogLookup(id: 44, name: 'Acme')],
    );
    addTearDown(cubit.close);
    CatalogLookup? changed;
    final picker = await pumpField(
      tester,
      cubit: cubit,
      onChanged: (value) => changed = value,
    );
    final context = tester.element(find.byType(AppEntityPicker<int>));

    final addFuture = picker.quickAdd!.onAdd(context, 'Acme');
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

  testWidgets('failed quick-create does not insert a brand', (tester) async {
    sl.registerSingleton<QuickCreateLauncher>(const _Launcher(id: null));
    final cubit = createCubit();
    addTearDown(cubit.close);
    final picker = await pumpField(tester, cubit: cubit);
    final context = tester.element(find.byType(AppEntityPicker<int>));

    final addFuture = picker.quickAdd!.onAdd(context, 'Rejected Brand');
    await tester.pumpAndSettle();

    expect(cubit.state.items, isEmpty);
    expect(await addFuture, isNull);
  });

  test('created brand outside the first server page is retained', () async {
    final initial = List.generate(
      100,
      (index) => CatalogLookup(id: index + 1, name: 'Brand $index'),
    );
    final cubit = createCubit(serverItems: initial);
    addTearDown(cubit.close);

    await cubit.load();
    expect(cubit.state.items, hasLength(25));
    expect(cubit.state.hasMore, isTrue);

    cubit.insertCreated(const CatalogLookup(id: 999, name: 'New Brand'));

    expect(cubit.state.items, hasLength(26));
    expect(cubit.state.items.where((item) => item.id == 999), hasLength(1));
  });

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
      final pending = Completer<int?>();
      final serverItems = <CatalogLookup>[];
      sl.registerSingleton<QuickCreateLauncher>(_Launcher(pending: pending));
      final cubit = createCubit(serverItems: serverItems);
      addTearDown(cubit.close);
      CatalogLookup? changed;
      final picker = await pumpField(
        tester,
        cubit: cubit,
        selectedId: 5,
        selectedName: 'Existing',
        onChanged: (value) => changed = value,
      );
      final context = tester.element(find.byType(AppEntityPicker<int>));
      final addFuture = picker.quickAdd!.onAdd(context, 'New Brand');

      await tester.pumpAndSettle();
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

      serverItems.add(const CatalogLookup(id: 44, name: 'New Brand'));
      pending.complete(44);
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
    await pumpField(tester, cubit: cubit);

    await tester.tap(
      find.descendant(
        of: find.byType(AppEntityPicker<int>),
        matching: find.byType(InkWell),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ListView), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -10000));
    await tester.pumpAndSettle();
    // Page two is appended below the previous scroll extent; move into it.
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();

    expect(find.text('Brand 25'), findsOneWidget);
    expect(cubit.state.page, greaterThan(1));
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
    await pumpField(tester, cubit: cubit);

    await tester.tap(
      find.descendant(
        of: find.byType(AppEntityPicker<int>),
        matching: find.byType(InkWell),
      ),
    );
    await tester.pumpAndSettle();
    final panel = find.byKey(const ValueKey<String>('app-entity-picker-panel'));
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

  testWidgets('product type picker selects one item with the shared pattern', (
    tester,
  ) async {
    setScreenSize(tester, const Size(390, 844));
    final cubit = createCubit(
      kind: CatalogLookupKind.productTypes,
      serverItems: const [
        CatalogLookup(id: 1, name: 'Type A', code: 'A'),
        CatalogLookup(id: 2, name: 'Type B', code: 'B'),
      ],
    );
    addTearDown(cubit.close);
    await cubit.load();

    CatalogLookup? changed;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: LookupSinglePickerField(
            spec: LookupFieldSpecs.productType,
            cubit: cubit,
            selectedId: 1,
            selectedName: 'Type A',
            enabled: true,
            readOnly: false,
            onChanged: (value) => changed = value,
          ),
        ),
      ),
    );

    await tester.tap(
      find.descendant(
        of: find.byType(AppEntityPicker<int>),
        matching: find.byType(InkWell),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Type B'));
    await tester.pumpAndSettle();

    expect(changed, const CatalogLookup(id: 2, name: 'Type B', code: 'B'));
  });

  testWidgets('product type quick-create uses the shared launcher', (
    tester,
  ) async {
    sl.registerSingleton<QuickCreateLauncher>(const _Launcher());
    final cubit = createCubit(
      kind: CatalogLookupKind.productTypes,
      serverItems: const [CatalogLookup(id: 44, name: 'Type C')],
    );
    addTearDown(cubit.close);
    await cubit.load();

    CatalogLookup? changed;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: LookupSinglePickerField(
            spec: LookupFieldSpecs.productType,
            cubit: cubit,
            selectedId: 1,
            selectedName: 'Type A',
            enabled: true,
            readOnly: false,
            onChanged: (value) => changed = value,
          ),
        ),
      ),
    );
    final picker = tester.widget<AppEntityPicker<int>>(
      find.byType(AppEntityPicker<int>),
    );
    expect(picker.canQuickAdd, isTrue);
    expect(picker.quickAdd, isNotNull);

    final context = tester.element(find.byType(AppEntityPicker<int>));
    final addFuture = picker.quickAdd!.onAdd(context, 'Type C');
    await tester.pumpAndSettle();

    final option = await addFuture;
    expect(option?.value, 44);
    expect(
      cubit.state.items,
      contains(const CatalogLookup(id: 44, name: 'Type C')),
    );
    picker.onChanged([44]);
    expect(changed, const CatalogLookup(id: 44, name: 'Type C'));
  });

  testWidgets('categories picker commits two categories and preserves names', (
    tester,
  ) async {
    setScreenSize(tester, const Size(390, 844));
    final serverItems = <CatalogLookup>[
      const CatalogLookup(id: 10, name: 'Clothing'),
      const CatalogLookup(id: 11, name: 'Shirts', parentId: 10),
    ];
    final repository = _LookupRepository(serverItems: serverItems);
    final cubit = LookupPickerCubit(
      kind: CatalogLookupKind.categories,
      searchLookup: SearchCatalogLookupUseCase(repository),
      getLookup: GetCatalogLookupUseCase(repository),
    );
    addTearDown(cubit.close);
    await cubit.load();

    Set<int>? changedIds;
    Map<int, String>? changedNames;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: BasicCategoriesField(
            cubit: cubit,
            selectedIds: const {},
            selectedNames: const {},
            knownCategories: const [],
            primaryCategoryId: null,
            readOnly: false,
            quickAdd: AppEntityQuickAdd<int>(
              label: 'Add category',
              onAdd: (context, name) async {
                final created = CatalogLookup(id: 12, name: name);
                serverItems.add(created);
                await cubit.refresh();
                return AppEntityOption<int>(
                  value: created.id,
                  label: created.name,
                );
              },
            ),
            onChanged: (ids, names) {
              changedIds = ids;
              changedNames = names;
            },
            onPrimaryChanged: (_) {},
          ),
        ),
      ),
    );
    expect(find.text('Add category'), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byType(AppEntityPicker<int>).first,
        matching: find.byType(InkWell),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'New category');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add category: New category'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clothing').first);
    await tester.tap(find.text('Clothing › Shirts').first);
    await tester.pumpAndSettle();
    expect(changedIds, isNull);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(changedIds, {10, 11, 12});
    expect(changedNames, {10: 'Clothing', 11: 'Shirts', 12: 'New category'});
  });
  testWidgets('category level filter uses stored parent IDs', (tester) async {
    setScreenSize(tester, const Size(390, 844));
    final cubit = createCubit(
      kind: CatalogLookupKind.categories,
      serverItems: const [],
    );
    addTearDown(cubit.close);
    await cubit.load();

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: BasicCategoriesField(
            cubit: cubit,
            selectedIds: const {2},
            selectedNames: const {2: 'Shirts'},
            knownCategories: const [
              CatalogLookup(id: 1, name: 'Clothing'),
              CatalogLookup(id: 2, name: 'Shirts', parentId: 1),
            ],
            primaryCategoryId: 2,
            readOnly: false,
            onChanged: (_, _) {},
            onPrimaryChanged: (_) {},
          ),
        ),
      ),
    );

    final picker = tester.widget<AppEntityPicker<int>>(
      find.descendant(
        of: find.byKey(const ValueKey<String>('basic-categories-picker')),
        matching: find.byType(AppEntityPicker<int>),
      ),
    );
    final subcategory = picker.options.singleWhere(
      (option) => option.value == 2,
    );
    expect(subcategory.label, 'Clothing › Shirts');
    final filters = picker.filters!
        .singleWhere((filter) => filter.id == 'category_level')
        .values;
    expect(
      filters
          .singleWhere((filter) => filter.id == 'subcategory')
          .matches(subcategory),
      isTrue,
    );
    expect(
      filters
          .singleWhere((filter) => filter.id == 'top_level')
          .matches(subcategory),
      isFalse,
    );
    final missingOption = const AppEntityOption<int>(
      value: 999,
      label: 'Missing category',
    );
    expect(
      filters
          .singleWhere((filter) => filter.id == 'top_level')
          .matches(missingOption),
      isFalse,
    );
    expect(
      filters
          .singleWhere((filter) => filter.id == 'subcategory')
          .matches(missingOption),
      isFalse,
    );
  });

  testWidgets('country single picker quick add selects refreshed lookup', (
    tester,
  ) async {
    final serverItems = <CatalogLookup>[
      const CatalogLookup(id: 1, name: 'Germany'),
    ];
    final repository = _LookupRepository(serverItems: serverItems);
    final cubit = LookupPickerCubit(
      kind: CatalogLookupKind.countries,
      searchLookup: SearchCatalogLookupUseCase(repository),
      getLookup: GetCatalogLookupUseCase(repository),
    );
    addTearDown(cubit.close);
    expect(
      QuickCreatePermissions.canQuickCreate(QuickCreateKind.country),
      isTrue,
    );
    sl.registerSingleton<QuickCreateLauncher>(
      _Launcher(
        id: 2,
        onLaunch: (name) {
          serverItems.add(CatalogLookup(id: 2, name: name ?? ''));
        },
      ),
    );
    CatalogLookup? selected;

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: LookupSinglePickerField(
            spec: LookupFieldSpecs.country,
            cubit: cubit,
            selectedId: 1,
            selectedName: 'Germany',
            readOnly: false,
            onChanged: (value) => selected = value,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'France');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add country: France'));
    await tester.pumpAndSettle();

    expect(selected, const CatalogLookup(id: 2, name: 'France'));
  });
}
