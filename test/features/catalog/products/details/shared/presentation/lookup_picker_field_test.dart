import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/catalog_lookup_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/data/repositories/catalog_lookup_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_categories_field.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import '../../../../support/fake_catalog_api_client.dart';
import '../../../../../../helpers/localized_app.dart';

LookupPickerCubit _cubit(
  FakeCatalogApiClient api, {
  CatalogLookupKind kind = CatalogLookupKind.brands,
}) {
  final repository = CatalogLookupRepositoryImpl(
    CatalogLookupRemoteDataSourceImpl(api),
  );
  return LookupPickerCubit(
    searchLookup: SearchCatalogLookupUseCase(repository),
    getLookup: GetCatalogLookupUseCase(repository),
    kind: kind,
  );
}

class _AccessRepository implements AccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(
      userId: 'test-user',
      username: 'Test',
      email: null,
      isSuperAdmin: false,
      roles: const [],
      permissions: {Permissions.masterData.manage},
      branches: const [
        AccessBranch(
          id: 1,
          code: 'MAIN',
          name: 'Main',
          canView: true,
          canOperate: true,
        ),
      ],
      warehouses: const [],
      posTerminals: const [],
    ),
  );
}

class _QuickCreateLauncher implements QuickCreateLauncher {
  @override
  Future<int?> launch(QuickCreateKind kind, {String? initialName}) async =>
      null;
}

Future<AccessCubit> _grantMasterDataPermission() async {
  final access = AccessCubit(
    getMyAccess: GetMyAccessUseCase(_AccessRepository()),
  );
  await access.load();
  sl.registerSingleton<AccessCubit>(access);
  sl.registerSingleton<QuickCreateLauncher>(_QuickCreateLauncher());
  return access;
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
            spec: LookupFieldSpecs.brand.copyWith(clearQuickAddLabelKey: true),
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
            spec: LookupFieldSpecs.brand.copyWith(clearQuickAddLabelKey: true),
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
            spec: LookupFieldSpecs.brand.copyWith(clearQuickAddLabelKey: true),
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

  testWidgets('shows quick-add button and add row when permission is granted', (
    tester,
  ) async {
    await sl.reset();
    final access = await _grantMasterDataPermission();
    addTearDown(() async {
      await access.close();
      await sl.reset();
    });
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
    expect(find.byTooltip('Add brand'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'New brand');
    await tester.pumpAndSettle();
    expect(find.text('Add brand: New brand'), findsOneWidget);
  });

  testWidgets(
    'does not pass quick-add permission for read-only or disabled fields',
    (tester) async {
      await sl.reset();
      final access = await _grantMasterDataPermission();
      addTearDown(() async {
        await access.close();
        await sl.reset();
      });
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

      final pickers = tester.widgetList<AppEntityPicker<int>>(
        find.byType(AppEntityPicker<int>),
      );
      expect(pickers, hasLength(2));
      expect(pickers.every((picker) => !picker.canQuickAdd), isTrue);
    },
  );

  testWidgets(
    'brand picker close resets the real cubit to the first full page',
    (tester) async {
      await sl.reset();
      addTearDown(sl.reset);
      setScreenSize(tester, const Size(900, 900));
      final rows = List.generate(
        25,
        (index) => <String, dynamic>{
          'id': index + 1,
          'name': 'Brand ${index + 1}',
          'slug': 'brand-${index + 1}',
          'code': 'B${index + 1}',
        },
      );
      final api = FakeCatalogApiClient()
        ..rows = rows
        ..totalCount = rows.length;
      final cubit = _cubit(api);
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.items, hasLength(25));

      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: LookupPickerField(
              spec: LookupFieldSpecs.brand.copyWith(
                clearQuickAddLabelKey: true,
              ),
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
      await tester.enterText(find.byType(TextField).last, 'Brand 2');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(cubit.state.query, 'Brand 2');

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(cubit.state.query, isEmpty);
      expect(cubit.state.page, 1);
      expect(cubit.state.items, hasLength(25));
      expect(api.lastRequest.page, 1);

      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).last).controller!.text,
        isEmpty,
      );
      expect(cubit.state.items, hasLength(25));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('categories picker close resets the real cubit to page one', (
    tester,
  ) async {
    setScreenSize(tester, const Size(900, 900));
    final rows = List.generate(
      25,
      (index) => <String, dynamic>{
        'id': index + 1,
        'name': 'Category ${index + 1}',
        'slug': 'category-${index + 1}',
        'code': 'C${index + 1}',
        'parent_id': null,
      },
    );
    final api = FakeCatalogApiClient()
      ..rows = rows
      ..totalCount = rows.length;
    final cubit = _cubit(api, kind: CatalogLookupKind.categories);
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.items, hasLength(25));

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
            onChanged: (_, __) {},
            onPrimaryChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Category 2');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(cubit.state.query, 'Category 2');

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(cubit.state.query, isEmpty);
    expect(cubit.state.page, 1);
    expect(cubit.state.items, hasLength(25));
    expect(api.lastRequest.page, 1);

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField).last).controller!.text,
      isEmpty,
    );
    expect(cubit.state.items, hasLength(25));
    expect(tester.takeException(), isNull);
  });
}
