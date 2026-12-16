import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/product_variant_record.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variant_options_record.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variant_unit_record.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variants_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/localization/variants_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';
import '../../../../../helpers/localized_app.dart';

Future<void> _pumpUi(WidgetTester tester) async {
  // The Sales Units table keeps an animated affordance alive; pump the route
  // transition without waiting for every ticker in the whole table to stop.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUpAll(() => useTranslations(const Locale('ar')));

  testWidgets(
    'saved color rename warns with N, cancel preserves data, confirm applies it',
    (tester) async {
      setScreenSize(tester, const Size(1366, 900));
      print('rename-saved: create fixture');
      final fixture = await _Fixture.create(
        records: const [
          ProductVariantRecord(
            id: 5,
            sku: 'SAVED-RED-S',
            productColorId: 7,
            sizeId: 10,
            unitId: 3,
          ),
        ],
        colors: const [
          {'key': 'id:7', 'id': 7, 'name': 'Red', 'sku_code': 'RED'},
        ],
        draftColorKey: 'id:7',
        draftSizeId: 20,
      );
      print('rename-saved: fixture ready');
      addTearDown(() async {
        print('rename-saved: unmount');
        await tester.pumpWidget(const SizedBox.shrink());
        print('rename-saved: close fixture');
        await fixture.close();
        print('rename-saved: cleanup complete');
      });
      final originalSkus = fixture.cubit.state.rows.map((row) => row.sku).toList();

      await tester.pumpWidget(fixture.app());
      print('rename-saved: app mounted');
      await _pumpUi(tester);
      print('rename-saved: initial frame');

      await tester.tap(find.text(ProductVariantsKeys.bulkRenameColor.ar));
      print('rename-saved: rename action tapped');
      await _pumpUi(tester);
      print('rename-saved: rename form shown');
      await tester.enterText(find.byType(TextFormField).last, 'Midnight');
      print('rename-saved: name entered');
      await tester.tap(find.text(ProductVariantsKeys.renameColorConfirmAction.ar));
      print('rename-saved: save tapped');
      await _pumpUi(tester);
      print('rename-saved: warning shown');

      const warning =
          'سيؤثر تغيير اسم اللون على العرض والطباعة لـ 2 متغير في هذا المنتج. لا يتغير SKU ولا الباركود ولا الأسعار.';
      expect(find.text(warning), findsOneWidget);
      await tester.tap(find.text(CommonKeys.cancel.ar));
      print('rename-saved: warning cancelled');
      await _pumpUi(tester);

      expect(fixture.cubit.state.colors.single.name, 'Red');
      expect(fixture.colorManager.lastName, isNull);

      await tester.tap(find.text(ProductVariantsKeys.renameColorConfirmAction.ar));
      print('rename-saved: save tapped second time');
      await _pumpUi(tester);
      expect(find.text(warning), findsOneWidget);
      await tester.tap(find.text(ProductVariantsKeys.renameColorConfirmAction.ar));
      print('rename-saved: confirm tapped');
      await _pumpUi(tester);
      print('rename-saved: confirm completed');

      expect(fixture.cubit.state.colors.single.name, 'Midnight');
      expect(fixture.cubit.state.rows.map((row) => row.sku), originalSkus);
      expect(fixture.colorManager.lastName, 'Midnight');
      expect(find.text(ProductVariantsKeys.renameColorConfirmTitle.ar), findsNothing);
      expect(tester.takeException(), isNull);
      print('rename-saved: test body complete');
    },
    timeout: const Timeout(Duration(seconds: 90)),
  );

  testWidgets('draft color rename applies directly without confirmation', (
    tester,
  ) async {
    setScreenSize(tester, const Size(1366, 900));
    final fixture = await _Fixture.create(
      colors: const [
        {
          'key': 'temp:color-a',
          'temp_id': 'color-a',
          'name': 'Red',
          'sku_code': 'RED',
        },
      ],
      draftColorKey: 'temp:color-a',
      draftSizeId: 10,
    );
    addTearDown(() async {
      print('rename-draft: unmount');
      await tester.pumpWidget(const SizedBox.shrink());
      print('rename-draft: close fixture');
      await fixture.close();
      print('rename-draft: cleanup complete');
    });

    await tester.pumpWidget(fixture.app());
    await _pumpUi(tester);
    await tester.tap(find.text(ProductVariantsKeys.bulkRenameColor.ar));
    await _pumpUi(tester);
    await tester.enterText(find.byType(TextFormField).last, 'Midnight');
    await tester.tap(find.text(ProductVariantsKeys.renameColorConfirmAction.ar));
    await _pumpUi(tester);

    expect(find.text(ProductVariantsKeys.renameColorConfirmTitle.ar), findsNothing);
    expect(fixture.cubit.state.colors.single.name, 'Midnight');
    expect(fixture.colorManager.lastName, 'Midnight');
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(seconds: 90)));

  testWidgets('mixed-color bulk selection disables rename and explains why', (
    tester,
  ) async {
    setScreenSize(tester, const Size(1366, 900));
    final fixture = await _Fixture.create(
      records: const [
        ProductVariantRecord(
          id: 5,
          sku: 'RED-S',
          productColorId: 7,
          sizeId: 10,
          unitId: 3,
        ),
        ProductVariantRecord(
          id: 6,
          sku: 'BLUE-M',
          productColorId: 8,
          sizeId: 20,
          unitId: 3,
        ),
      ],
      colors: const [
        {'key': 'id:7', 'id': 7, 'name': 'Red', 'sku_code': 'RED'},
        {'key': 'id:8', 'id': 8, 'name': 'Blue', 'sku_code': 'BLU'},
      ],
    );
    addTearDown(() async {
      print('rename-mixed: unmount');
      await tester.pumpWidget(const SizedBox.shrink());
      print('rename-mixed: close fixture');
      await fixture.close();
      print('rename-mixed: cleanup complete');
    });

    await tester.pumpWidget(fixture.app());
    await _pumpUi(tester);

    final label = find.text(ProductVariantsKeys.bulkRenameColor.ar);
    expect(label, findsOneWidget);
    final button = find.ancestor(of: label, matching: find.byType(AppButton)).first;
    expect(tester.widget<AppButton>(button).onPressed, isNull);
    expect(
      find.byTooltip(ProductVariantsKeys.bulkRenameColorMixed.ar),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(seconds: 90)));
}

class _Fixture {
  _Fixture({
    required this.hub,
    required this.snapshots,
    required this.cubit,
    required this.scope,
    required this.accessCubit,
    required this.colorManager,
  });

  final ProductPreviewHub hub;
  final ProductPreviewSnapshotStore snapshots;
  final VariantsSectionCubit cubit;
  final ProductDetailsScope scope;
  final AccessCubit accessCubit;
  final _ColorManager colorManager;

  Widget app() => buildTestApp(
    locale: const Locale('ar'),
    home: BlocProvider.value(
      value: accessCubit,
      child: Scaffold(body: VariantsBlock(scope: scope)),
    ),
  );

  static Future<_Fixture> create({
    List<ProductVariantRecord> records = const [],
    required List<Map<String, Object?>> colors,
    String? draftColorKey,
    int? draftSizeId,
  }) async {
    final hub = ProductPreviewHub();
    final snapshots = ProductPreviewSnapshotStore(hub);
    hub.publish(IdentityPreviewSlice({'model_code': 'TS01'}));
    hub.publish(ColorsPreviewSlice(colors));
    hub.publish(SizesPreviewSlice([
      {'size_id': 10, 'name': 'Small', 'code': 'S'},
      {'size_id': 20, 'name': 'Medium', 'code': 'M'},
    ]));
    print('fixture: previews published');
    await pumpEventQueue();
    print('fixture: preview events drained');

    final viewController = SalesUnitsViewController();
    final scope = ProductDetailsScope(
      productId: 7,
      readOnly: false,
      canManage: true,
      registry: ProductDraftRegistry(),
      previewHub: hub,
      salesUnitsViewController: viewController,
    );
    final cubit = VariantsSectionCubit(
      productId: 7,
      repository: _VariantsRepository(records),
      scope: scope,
      previewSnapshots: snapshots,
    );
    print('fixture: cubit loading');
    await cubit.load();
    print('fixture: cubit loaded');

    final colorManager = _ColorManager();
    scope.ensure(ProductSectionKey.colors, () => colorManager);
    scope.ensure(ProductSectionKey.variants, () => cubit);

    final selected = <String>{for (final row in cubit.state.rows) row.key};
    if (draftColorKey != null) {
      cubit.selectColorForNew(draftColorKey);
      cubit.selectSizeForNew(draftSizeId);
      cubit.selectUnitForNew(3);
      print('fixture: add draft');
      if (!cubit.addSelectedVariant()) {
        throw StateError('The test draft variant could not be created.');
      }
      selected.add(cubit.state.rows.last.key);
      print('fixture: draft added');
    }
    viewController
      ..toggleSelectionMode()
      ..setSelectedRowKeys(selected);

    final accessCubit = AccessCubit(
      getMyAccess: GetMyAccessUseCase(_AccessRepository()),
    );
    await accessCubit.load();
    print('fixture: access loaded');

    return _Fixture(
      hub: hub,
      snapshots: snapshots,
      cubit: cubit,
      scope: scope,
      accessCubit: accessCubit,
      colorManager: colorManager,
    );
  }

  Future<void> close() async {
    print('fixture.close: scope dispose');
    scope.dispose();
    print('fixture.close: cubit close');
    await cubit.close();
    print('fixture.close: access close');
    await accessCubit.close();
    print('fixture.close: snapshots close');
    await snapshots.close();
    print('fixture.close: hub close');
    await hub.close();
    print('fixture.close: done');
  }
}

class _VariantsRepository implements VariantsRepository {
  const _VariantsRepository(this.records);

  final List<ProductVariantRecord> records;

  @override
  Future<Either<Failure, List<ProductVariantRecord>>> load(int productId) async =>
      Right(records);

  @override
  Future<Either<Failure, VariantOptionsRecord>> loadOptions(int productId) async =>
      Right(
        VariantOptionsRecord(
          modelCode: 'TS01',
          colors: const [],
          sizes: const [],
        ),
      );

  @override
  Future<Either<Failure, List<String>>> reserveVariantSkus(
    List<String> baseSkus,
  ) async => Right(baseSkus);

  @override
  Future<Either<Failure, List<VariantUnitRecord>>> loadUnits() async =>
      const Right([VariantUnitRecord(id: 3, name: 'Piece', symbol: 'pc')]);
}

class _ColorManager implements ProductSection, ProductDetailsColorManager {
  String? lastName;

  @override
  ProductSectionKey get sectionKey => ProductSectionKey.colors;
  @override
  bool get isDirty => false;
  @override
  int get dirtyChanges => 0;
  @override
  List<SectionIssue> validate() => const [];
  @override
  Map<String, Object?> buildPayload() => const {};
  @override
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  }) {}
  @override
  void discard() {}
  @override
  AppKey? renameColor(String colorKey, String newName, {String? newSwatch}) {
    lastName = newName;
    return null;
  }
}

class _AccessRepository implements AccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(
      userId: 'test-user',
      username: 'test',
      email: null,
      isSuperAdmin: false,
      roles: const [],
      permissions: const {Permission('catalog.manage')},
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
