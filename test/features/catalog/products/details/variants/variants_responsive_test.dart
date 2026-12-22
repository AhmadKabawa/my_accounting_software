import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_panel_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_shell_keys.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_row.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_sales_units_body_layout.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/product_variant_record.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variant_unit_record.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variant_options_record.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variants_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/localization/variants_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/sections/product_blocks.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));
  testWidgets(
    'add mode has its own choices and preserves the existing selection',
    (tester) async {
      final hub = ProductPreviewHub();
      final snapshots = ProductPreviewSnapshotStore(hub);
      hub.publish(IdentityPreviewSlice({'model_code': 'TS01'}));
      hub.publish(
        ColorsPreviewSlice([
          {'key': 'id:7', 'id': 7, 'name': 'Navy'},
          {'key': 'id:8', 'id': 8, 'name': 'Blue'},
        ]),
      );
      hub.publish(
        SizesPreviewSlice([
          {'size_id': 10, 'name': 'Small', 'code': 'S'},
          {'size_id': 20, 'name': 'Medium', 'code': 'M'},
        ]),
      );
      await tester.pump();
      final controller = SalesUnitsViewController()
        ..setSelectedRowKeys({'id:5'});
      final registry = ProductDraftRegistry();
      final scope = ProductDetailsScope(
        productId: 7,
        readOnly: false,
        canManage: true,
        registry: registry,
        previewHub: hub,
        salesUnitsViewController: controller,
      );
      final cubit = VariantsSectionCubit(
        productId: 7,
        repository: _VariantsRepository(),
        scope: scope,
        previewSnapshots: snapshots,
      );
      addTearDown(() async {
        await cubit.close();
        scope.dispose();
        registry.dispose();
        await snapshots.close();
        await hub.close();
      });
      scope.ensure(ProductSectionKey.variants, () => cubit);
      await cubit.load();
      setScreenSize(tester, const Size(390, 844));
      await tester.pumpWidget(
        RepositoryProvider.value(
          value: snapshots,
          child: buildTestApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: ProductSalesUnitsBodyLayout(
                  tabs: VariantsBlock(scope: scope),
                  scope: scope,
                  previewColumnBuilder: ({required isDesktop}) =>
                      const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(SalesUnitsShellKeys.primaryAdd.en));
      await tester.pumpAndSettle();
      final panel = find.byType(AppDetailsPanel);
      Finder inPanel(Finder finder) =>
          find.descendant(of: panel, matching: finder);
      expect(inPanel(find.byType(AppMenu)), findsNothing);
      expect(
        inPanel(find.text(SalesUnitsPanelKeys.shortcutVisible.en)),
        findsNothing,
      );
      expect(inPanel(find.text('Piece')), findsOneWidget);
      for (final label in ['Blue', 'Medium']) {
        final chip = inPanel(find.text(label));
        await tester.ensureVisible(chip);
        await tester.tap(chip);
        await tester.pump();
      }
      final run = inPanel(
        find.widgetWithText(AppButton, SalesUnitsKeys.addNewVariant.en),
      );
      await tester.tap(run);
      await tester.pumpAndSettle();
      expect(cubit.state.rows, hasLength(2));
      expect(controller.state.selectedRowKeys, {'id:5'});
      expect(panel, findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  const widths = [390.0, 800.0, 1366.0];
  const locales = [Locale('en'), Locale('ar')];
  const directions = [TextDirection.ltr, TextDirection.rtl];
  final themes = [AppTheme.light(), AppTheme.dark()];

  for (final locale in locales) {
    for (final width in widths) {
      for (final direction in directions) {
        for (final theme in themes) {
          testWidgets(
            'variants editor renders at $width, $direction, $theme, ${locale.languageCode}',
            (tester) async {
              final hub = ProductPreviewHub();
              final snapshots = ProductPreviewSnapshotStore(hub);
              hub.publish(IdentityPreviewSlice({'model_code': 'TS01'}));
              hub.publish(
                ColorsPreviewSlice([
                  {'key': 'id:7', 'id': 7, 'name': 'Navy'},
                  {'key': 'id:8', 'id': 8, 'name': 'Blue'},
                ]),
              );
              hub.publish(
                SizesPreviewSlice([
                  {'size_id': 10, 'name': 'Small', 'code': 'S'},
                  {'size_id': 20, 'name': 'Medium', 'code': 'M'},
                ]),
              );
              // Flush the hub's broadcast events without waiting for the stream
              // to become idle (the snapshot subscription is intentionally open).
              await tester.pump();
              final salesUnitsViewController = SalesUnitsViewController();
              final scope = ProductDetailsScope(
                productId: 7,
                readOnly: false,
                canManage: false,
                registry: ProductDraftRegistry(),
                previewHub: hub,
                salesUnitsViewController: salesUnitsViewController,
              );
              final cubit = VariantsSectionCubit(
                productId: 7,
                repository: _VariantsRepository(),
                scope: scope,
                previewSnapshots: snapshots,
              );
              await cubit.load();
              cubit.selectUnitForNew(3);
              cubit.selectColorForNew('id:8');
              cubit.selectSizeForNew(20);
              expect(cubit.addSelectedVariant(), isTrue);
              scope.ensure(ProductSectionKey.variants, () => cubit);

              setScreenSize(tester, Size(width, 900));
              await tester.pumpWidget(
                RepositoryProvider<ProductPreviewSnapshotStore>.value(
                  value: snapshots,
                  child: buildTestApp(
                    theme: theme,
                    direction: direction,
                    locale: locale,
                    home: Scaffold(
                      body: SingleChildScrollView(
                        child: ProductSalesUnitsBodyLayout(
                          tabs: VariantsBlock(scope: scope),
                          scope: scope,
                          previewColumnBuilder: ({required isDesktop}) =>
                              const Text('Product preview'),
                        ),
                      ),
                    ),
                  ),
                ),
              );

              expect(
                find.byType(SalesUnitsTable<SalesUnitsTableRow<Object>>),
                findsOneWidget,
              );
              expect(find.text('TS01-C7-S'), findsWidgets);
              expect(find.text('Blue · Medium'), findsOneWidget);
              expect(find.byType(AppButton), findsWidgets);
              expect(
                find.text('Review and generate missing combinations'),
                findsNothing,
              );
              expect(tester.takeException(), isNull);

              await tester.tap(find.text('TS01-C7-S').first);
              await tester.pumpAndSettle();
              // Tablet has a docked panel when the content width permits it.
              if (width == 390) {
                expect(find.byType(BottomSheet), findsOneWidget);
              } else {
                expect(find.byType(BottomSheet), findsNothing);
              }
              expect(find.byType(AppDetailsPanel), findsOneWidget);
              expect(
                find.text(ProductVariantsKeys.editVariant.en),
                findsOneWidget,
              );
              expect(find.byType(Dialog), findsNothing);
              expect(tester.takeException(), isNull);

              await tester.pumpWidget(const SizedBox.shrink());
              // Let widget-owned Bloc subscriptions finish cancelling before
              // awaiting Cubit.close(), which waits for its state stream.
              await tester.pump();
              // Stream-controller shutdown needs the real async event loop;
              // run it outside widget-test fake time after the tree is unmounted.
              await tester.runAsync(() => cubit.close());
              scope.dispose();
              await tester.runAsync(() async {
                await snapshots.close();
                await hub.close();
              });
            },
            timeout: const Timeout(Duration(seconds: 60)),
          );
        }
      }
    }
  }
}

class _VariantsRepository implements VariantsRepository {
  @override
  Future<Either<Failure, List<ProductVariantRecord>>> load(
    int productId,
  ) async => const Right([
    ProductVariantRecord(
      id: 5,
      sku: 'TS01-C7-S',
      productColorId: 7,
      sizeId: 10,
      unitId: 3,
      variantName: 'Navy - Small',
      variantNameSource: 'generated',
    ),
  ]);

  @override
  Future<Either<Failure, VariantOptionsRecord>> loadOptions(
    int productId,
  ) async => Right(
    VariantOptionsRecord(modelCode: 'TS01', colors: const [], sizes: const []),
  );

  @override
  Future<Either<Failure, List<String>>> reserveVariantSkus(
    List<String> baseSkus,
  ) async => Right(baseSkus);

  @override
  Future<Either<Failure, List<VariantUnitRecord>>> loadUnits() async =>
      const Right([VariantUnitRecord(id: 3, name: 'Piece', symbol: 'pc')]);
}
