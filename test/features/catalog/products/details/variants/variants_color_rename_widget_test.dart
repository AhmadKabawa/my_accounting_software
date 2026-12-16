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
  // Advance route transitions without waiting for persistent text-cursor/table tickers.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUpAll(() => useTranslations(const Locale('ar')));

  testWidgets(
    'saved color rename warns with N, cancel preserves data, confirm applies it',
    (tester) async {
      setScreenSize(tester, const Size(1366, 900));
      print('STEP saved: before fixture.create');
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
      print('STEP saved: after fixture.create');
      addTearDown(() async {
        print('STEP saved teardown: before pumpWidget');
        await tester.pumpWidget(const SizedBox.shrink());
        print('STEP saved teardown: after pumpWidget, before close');
        await fixture.close();
        print('STEP saved teardown: after close');
      });
      final originalSkus = fixture.cubit.state.rows.map((row) => row.sku).toList();

      print('STEP saved: before pumpWidget');
      await tester.pumpWidget(fixture.app());
      print('STEP saved: after pumpWidget, before _pumpUi');
      await _pumpUi(tester);
      print('STEP saved: after _pumpUi initial');

      print('STEP saved: before tap bulk rename');
      await tester.tap(find.text(ProductVariantsKeys.bulkRenameColor.ar));
      print('STEP saved: after tap bulk rename');
      await _pumpUi(tester);
      print('STEP saved: after pump rename dialog');
      await tester.enterText(find.byType(TextFormField).last, 'Midnight');
      print('STEP saved: after enterText');
      await tester.tap(find.text(ProductVariantsKeys.renameColorConfirmAction.ar));
      print('STEP saved: after tap rename confirm');
      await _pumpUi(tester);
      print('STEP saved: after pump warning');

      const warning =
          'سيؤثر تغيير اسم اللون على العرض والطباعة لـ 2 متغير في هذا المنتج. لا يتغير SKU ولا الباركود ولا الأسعار.';
      expect(find.text(warning), findsOneWidget);
      await tester.tap(find.text(CommonKeys.cancel.ar));
      print('STEP saved: after tap cancel');
      await _pumpUi(tester);
      print('STEP saved: after pump cancel');

      expect(fixture.cubit.state.colors.single.name, 'Red');
      expect(fixture.colorManager.lastName, isNull);

      await tester.tap(find.text(ProductVariantsKeys.renameColorConfirmAction.ar));
      print('STEP saved: after second tap rename confirm');
      await _pumpUi(tester);
      print('STEP saved: after second warning pump');
      expect(find.text(warning), findsOneWidget);
      await tester.tap(find.text(ProductVariantsKeys.renameColorConfirmAction.ar));
      print('STEP saved: after confirm warning action');
      await _pumpUi(tester);
      print('STEP saved: after final pump');

      expect(fixture.cubit.state.colors.single.name, 'Midnight');
      expect(fixture.cubit.state.rows.map((row) => row.sku), originalSkus);
      expect(fixture.colorManager.lastName, 'Midnight');
      expect(find.text(ProductVariantsKeys.renameColorConfirmTitle.ar), findsNothing);
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(seconds: 60)),
  );

  testWidgets('draft color rename applies directly without confirmation', (
    tester,
  ) async {
    setScreenSize(tester, const Size(1366, 900));
    print('STEP draft: before fixture.create');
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
    print('STEP draft: after fixture.create');
    addTearDown(() async {
      print('STEP draft teardown: before pumpWidget');
      await tester.pumpWidget(const SizedBox.shrink());
      print('STEP draft teardown: after pumpWidget, before close');
      await fixture.close();
      print('STEP draft teardown: after close');
    });

    print('STEP draft: before pumpWidget');
    await tester.pumpWidget(fixture.app());
    print('STEP draft: after pumpWidget');
    await _pumpUi(tester);
    print('STEP draft: after initial _pumpUi');
    await tester.tap(find.text(ProductVariantsKeys.bulkRenameColor.ar));
    print('STEP draft: after tap bulk rename');
    await _pumpUi(tester);
    print('STEP draft: after rename dialog pump');
    await tester.enterText(find.byType(TextFormField).last, 'Midnight');
    print('STEP draft: after enterText');
    await tester.tap(find.text(ProductVariantsKeys.renameColorConfirmAction.ar));
    print('STEP draft: after tap confirm');
    await _pumpUi(tester);
    print('STEP draft: after final pump');

    expect(find.text(ProductVariantsKeys.renameColorConfirmTitle.ar), findsNothing);
    expect(fixture.cubit.state.colors.single.name, 'Midnight');
    expect(fixture.colorManager.lastName, 'Midnight');
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(seconds: 60)));

  testWidgets('mixed-color bulk selection disables rename and explains why', (
    tester,
  ) async {
    setScreenSize(tester, const Size(1366, 900));
    print('STEP mixed: before fixture.create');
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
    print('STEP mixed: after fixture.create');
    addTearDown(() async {
      print('STEP mixed teardown: before pumpWidget');
      await tester.pumpWidget(const SizedBox.shrink());
      print('STEP mixed teardown: after pumpWidget, before close');
      await fixture.close();
      print('STEP mixed teardown: after close');
    });

    print('STEP mixed: before pumpWidget');
    await tester.pumpWidget(fixture.app());
    print('STEP mixed: after pumpWidget');
    await _pumpUi(tester);
    print('STEP mixed: after _pumpUi');

    final label = find.text(ProductVariantsKeys.bulkRenameColor.ar);
    expect(label, findsOneWidget);
    final button = find.ancestor(of: label, matching: find.byType(AppButton)).first;
    expect(tester.widget<AppButton>(button).onPressed, isNull);
    expect(
      find.byTooltip(ProductVariantsKeys.bulkRenameColorMixed.ar),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(seconds: 60)));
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
    print('STEP fixture: before hub');
    final hub = ProductPreviewHub();
    final snapshots = ProductPreviewSnapshotStore(hub);
    hub.publish(IdentityPreviewSlice({'model_code': 'TS01'}));
    hub.publish(ColorsPreviewSlice(colors));
    hub.publish(SizesPreviewSlice([
      {'size_id': 10, 'name': 'Small', 'code': 'S'},
      {'size_id': 20, 'name': 'Medium', 'code': 'M'},
    ]));
    print('STEP fixture: after hub.publish');
    // PreviewHub broadcasts asynchronously; one event-loop turn delivers the slices.
    print('STEP fixture: before Future.delayed');
    await Future<void>.delayed(Duration.zero);
    print('STEP fixture: after Future.delayed');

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
    print('STEP fixture: before cubit.load');
    await cubit.load();
    print('STEP fixture: after cubit.load');

    final colorManager = _ColorManager();
    scope.ensure(ProductSectionKey.colors, () => colorManager);
    scope.ensure(ProductSectionKey.variants, () => cubit);

    final selected = <String>{for (final row in cubit.state.rows) row.key};
    if (draftColorKey != null) {
      cubit.selectColorForNew(draftColorKey);
      cubit.selectSizeForNew(draftSizeId);
      cubit.selectUnitForNew(3);
      if (!cubit.addSelectedVariant()) {
        throw StateError('The test draft variant could not be created.');
      }
      selected.add(cubit.state.rows.last.key);
    }
    print('STEP fixture: before selection setup');
    viewController
      ..toggleSelectionMode()
      ..setSelectedRowKeys(selected);
    print('STEP fixture: after selection setup');

    final accessCubit = AccessCubit(
      getMyAccess: GetMyAccessUseCase(_AccessRepository()),
    );
    print('STEP fixture: before accessCubit.load');
    await accessCubit.load();
    print('STEP fixture: after accessCubit.load');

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
    print('STEP close: before scope.dispose');
    scope.dispose();
    print('STEP close: after scope.dispose, before cubit.close');
    await cubit.close();
    print('STEP close: after cubit.close, before accessCubit.close');
    await accessCubit.close();
    print('STEP close: after accessCubit.close, before snapshots.close');
    await snapshots.close();
    print('STEP close: after snapshots.close, before hub.close');
    await hub.close();
    print('STEP close: after hub.close');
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
