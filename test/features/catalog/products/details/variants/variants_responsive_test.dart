import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/view_mode_switcher.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_sales_units_body_layout.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/product_variant_record.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variant_unit_record.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variant_options_record.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variants_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/sections/variant_matrix_panel.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));
  const widths = [390.0, 768.0, 1366.0];
  const directions = [TextDirection.ltr, TextDirection.rtl];
  final themes = [AppTheme.light(), AppTheme.dark()];

  for (final width in widths) {
    for (final direction in directions) {
      for (final theme in themes) {
        testWidgets(
          'variants editor renders at $width, $direction, $theme',
          (tester) async {
            final hub = ProductPreviewHub();
            final snapshots = ProductPreviewSnapshotStore(hub);
            hub.publish(IdentityPreviewSlice({'model_code': 'TS01'}));
            hub.publish(ColorsPreviewSlice([
              {'key': 'id:7', 'id': 7, 'name': 'Navy'},
            ]));
            hub.publish(SizesPreviewSlice([
              {'size_id': 10, 'name': 'Small', 'code': 'S'},
            ]));
            // Flush the hub's broadcast events without waiting for the stream
            // to become idle (the snapshot subscription is intentionally open).
            await tester.pump();
            final scope = ProductDetailsScope(
              productId: 7,
              readOnly: false,
              canManage: true,
              registry: ProductDraftRegistry(),
              previewHub: hub,
            );
            final cubit = VariantsSectionCubit(
              productId: 7,
              repository: _VariantsRepository(),
              scope: scope,
              previewSnapshots: snapshots,
            );
            await cubit.load();
            cubit.selectUnitForNew(3);
            scope.ensure(ProductSectionKey.variants, () => cubit);

            setScreenSize(tester, Size(width, 900));
            await tester.pumpWidget(
              RepositoryProvider<ProductPreviewSnapshotStore>.value(
                value: snapshots,
                child: buildTestApp(
                  theme: theme,
                  direction: direction,
                  locale: const Locale('en'),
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

            expect(find.byType(VariantMatrixPanel), findsOneWidget);
            await tester.tap(find.text('Generate variants'));
            await tester.pumpAndSettle();
            expect(find.text('Unit for new variants'), findsOneWidget);
            expect(
              find.text(
                'Units added in Unit Management appear here as options only. The selection applies to variants you create next; each variant can have a different unit assigned in its card.',
              ),
              findsOneWidget,
            );
            await tester.tap(find.text('Generate variants').last);
            await tester.pumpAndSettle();
            expect(cubit.state.rows, hasLength(1));
            expect(cubit.state.rows.single.unitId, 3);
            expect(find.text('TS01-C7-S'), findsWidgets);
            expect(find.text('Unit assigned to this variant'), findsOneWidget);

            await tester.tap(find.byType(ViewModeSwitcher));
            await tester.pumpAndSettle();
            await tester.tap(find.text('List view'));
            await tester.pumpAndSettle();
            expect(find.byType(VariantMatrixPanel), findsNothing);
            expect(find.text('TS01-C7-S'), findsWidgets);
            await tester.tap(find.text('TS01-C7-S').last);
            await tester.pumpAndSettle();
            expect(find.text('Unit assigned to this variant'), findsOneWidget);
            expect(
              find.text(
                'This unit belongs to this variant only. Adding a unit in Unit Management only makes it available as an option; it does not assign it automatically. Changing the new-variant unit does not affect existing variants.',
              ),
              findsOneWidget,
            );
            await tester.tap(find.text('Done'));
            await tester.pumpAndSettle();
            if (width >= 900) {
              expect(find.byType(AppDetailsPanel), findsOneWidget);
            }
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

class _VariantsRepository implements VariantsRepository {
  @override
  Future<Either<Failure, List<ProductVariantRecord>>> load(int productId) async => const Right([]);

  @override
  Future<Either<Failure, VariantOptionsRecord>> loadOptions(int productId) async =>
      Right(VariantOptionsRecord(modelCode: 'TS01', colors: const [], sizes: const []));

  @override
  Future<Either<Failure, List<String>>> reserveVariantSkus(List<String> baseSkus) async => Right(baseSkus);

  @override
  Future<Either<Failure, List<VariantUnitRecord>>> loadUnits() async => const Right([
    VariantUnitRecord(id: 3, name: 'Piece', symbol: 'pc'),
  ]);
}
