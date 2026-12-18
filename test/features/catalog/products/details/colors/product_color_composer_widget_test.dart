import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/entities/product_color.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/repositories/product_color_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/use_cases/product_color_use_cases.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_composer_dialog.dart';
import '../../../../../helpers/localized_app.dart';

class _ComposerColorRepository implements ProductColorRepository {
  _ComposerColorRepository({this.usedIds = const {}});

  final Set<int> usedIds;

  @override
  Future<Either<Failure, List<ProductColor>>> getProductColors(
    int productId,
  ) async => const Right([]);

  @override
  Future<Either<Failure, List<ProductColorReference>>>
  getActiveReferenceColors() async => const Right([
    ProductColorReference(
      id: 1,
      name: 'Black',
      code: 'BLK',
      hex: '#000000',
      isActive: true,
    ),
    ProductColorReference(
      id: 2,
      name: 'Red',
      code: 'RED',
      hex: '#FF0000',
      isActive: true,
    ),
  ]);

  @override
  Future<Either<Failure, Set<int>>> getColorIdsUsedByVariants(
    int productId,
  ) async => Right(usedIds);
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('adds and removes a color within one composite part', (
    tester,
  ) async {
    final repository = _ComposerColorRepository();
    final hub = ProductPreviewHub();
    final cubit = ProductColorsCubit(
      productId: 7,
      getProductColors: GetProductColorsUseCase(repository),
      getReferences: GetActiveReferenceColorsUseCase(repository),
      getUsedColors: GetColorIdsUsedByVariantsUseCase(repository),
      previewHub: hub,
    );
    await cubit.load();
    addTearDown(() async {
      await cubit.close();
      await hub.close();
    });

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: ProductColorComposerDialog(
            cubit: cubit,
            canManage: true,
            composite: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Remove component'), findsNWidgets(2));

    final addColorButton = find.byKey(
      const ValueKey<String>('product-color-part-add-component-0'),
    );
    await tester.ensureVisible(addColorButton);
    await tester.pumpAndSettle();
    await tester.tap(addColorButton);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove component'), findsNWidgets(3));

    await tester.tap(find.byTooltip('Remove component').first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove component'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'blocks removing parts and colors from a variant-used product color',
    (tester) async {
      const initial = ProductColor(
        id: 1,
        name: 'Two-part outfit',
        sortOrder: 0,
        parts: [
          ProductColorPart(
            partName: 'Top',
            components: [
              ProductColorComponent(
                colorId: 1,
                colorName: 'Black',
                percentage: 50,
                isPrimary: true,
                sortOrder: 0,
                isActive: true,
                code: 'BLK',
              ),
              ProductColorComponent(
                colorId: 2,
                colorName: 'Red',
                percentage: 50,
                isPrimary: false,
                sortOrder: 1,
                isActive: true,
                code: 'RED',
              ),
            ],
          ),
          ProductColorPart(
            partName: 'Trousers',
            components: [
              ProductColorComponent(
                colorId: 1,
                colorName: 'Black',
                percentage: 50,
                isPrimary: false,
                sortOrder: 0,
                isActive: true,
                code: 'BLK',
              ),
              ProductColorComponent(
                colorId: 2,
                colorName: 'Red',
                percentage: 50,
                isPrimary: false,
                sortOrder: 1,
                isActive: true,
                code: 'RED',
              ),
            ],
          ),
        ],
      );
      final repository = _ComposerColorRepository(usedIds: const {1});
      final hub = ProductPreviewHub();
      final cubit = ProductColorsCubit(
        productId: 7,
        getProductColors: GetProductColorsUseCase(repository),
        getReferences: GetActiveReferenceColorsUseCase(repository),
        getUsedColors: GetColorIdsUsedByVariantsUseCase(repository),
        previewHub: hub,
      );
      await cubit.load();
      addTearDown(() async {
        await cubit.close();
        await hub.close();
      });

      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: ProductColorComposerDialog(
              cubit: cubit,
              canManage: true,
              initial: initial,
              composite: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const lockedTooltip = 'Linked to a variant and cannot be removed.';
      final removeActions = find.byTooltip(lockedTooltip);
      expect(removeActions, findsNWidgets(6));
      await tester.tap(removeActions.first);
      await tester.pumpAndSettle();
      expect(find.byTooltip(lockedTooltip), findsNWidgets(6));
      expect(find.text(lockedTooltip), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
