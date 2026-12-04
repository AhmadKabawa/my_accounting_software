import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/entities/product_color.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/repositories/product_color_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/use_cases/product_color_use_cases.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_blocks.dart';
import '../../../../../helpers/localized_app.dart';

class _ReadOnlyColorRepository implements ProductColorRepository {
  @override
  Future<Either<Failure, List<ProductColor>>> getProductColors(
    int productId,
  ) async => Right([
    const ProductColor(
      id: 4,
      name: 'Navy and white',
      sortOrder: 0,
      parts: [
        ProductColorPart(
          components: [
            ProductColorComponent(
              colorId: 1,
              colorName: 'Navy',
              percentage: 60,
              isPrimary: true,
              sortOrder: 0,
              isActive: true,
              hex: '#112233',
            ),
            ProductColorComponent(
              colorId: 2,
              colorName: 'White',
              percentage: 40,
              isPrimary: false,
              sortOrder: 1,
              isActive: true,
              hex: '#FFFFFF',
            ),
          ],
        ),
      ],
    ),
  ]);

  @override
  Future<Either<Failure, List<ProductColorReference>>>
  getActiveReferenceColors() async =>
      const Right<Failure, List<ProductColorReference>>([]);

  @override
  Future<Either<Failure, Set<int>>> getColorIdsUsedByVariants(
    int productId,
  ) async => const Right<Failure, Set<int>>({});
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets(
    'archived read-only product hides color edit, remove, and add actions',
    (tester) async {
      setScreenSize(tester, const Size(900, 900));
      final hub = ProductPreviewHub();
      final repository = _ReadOnlyColorRepository();
      sl.registerFactoryParam<ProductColorsCubit, int, ProductPreviewHub>(
        (productId, previewHub) => ProductColorsCubit(
          productId: productId,
          getProductColors: GetProductColorsUseCase(repository),
          getReferences: GetActiveReferenceColorsUseCase(repository),
          getUsedColors: GetColorIdsUsedByVariantsUseCase(repository),
          previewHub: previewHub,
        ),
      );
      addTearDown(() => sl.unregister<ProductColorsCubit>());
      final scope = ProductDetailsScope(
        productId: 7,
        readOnly: true,
        canManage: true,
        registry: ProductDraftRegistry(),
      );

      await tester.pumpWidget(
        buildTestApp(
          theme: AppTheme.light(),
          direction: TextDirection.ltr,
          locale: const Locale('en'),
          home: RepositoryProvider<ProductPreviewHub>.value(
            value: hub,
            child: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    ColorPaletteBlock(scope: scope),
                    AddColorBlock(scope: scope),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Edit'), findsNothing);
      expect(find.text('Remove'), findsNothing);
      expect(find.text('Simple color'), findsNothing);
      expect(find.text('Composite color'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      final cubit = scope.loadedSections.whereType<ProductColorsCubit>().single;
      await cubit.close();
      await hub.close();
    },
  );
}
