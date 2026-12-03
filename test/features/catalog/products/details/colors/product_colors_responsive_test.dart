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

class _ColorRepository implements ProductColorRepository {
  @override
  Future<Either<Failure, List<ProductColor>>> getProductColors(int productId) async =>
      Right([
        const ProductColor(
          id: 31,
          name: 'Very long product color composition name for responsive layout',
          sortOrder: 0,
          parts: [
            ProductColorPart(
              partName: 'Main panel',
              components: [
                ProductColorComponent(
                  colorId: 1,
                  colorName: 'Deep navy',
                  percentage: 40,
                  isPrimary: true,
                  sortOrder: 0,
                  isActive: true,
                  hex: '#14243A',
                  persistedColorId: 1,
                ),
                ProductColorComponent(
                  colorId: 2,
                  colorName: 'Warm white',
                  percentage: 30,
                  isPrimary: false,
                  sortOrder: 1,
                  isActive: true,
                  hex: '#F5F0E6',
                  persistedColorId: 2,
                ),
                ProductColorComponent(
                  colorId: 3,
                  colorName: 'Orange accent',
                  percentage: 30,
                  isPrimary: false,
                  sortOrder: 2,
                  isActive: true,
                  hex: '#E46B32',
                  persistedColorId: 3,
                ),
              ],
            ),
          ],
        ),
      ]);

  @override
  Future<Either<Failure, List<ProductColorReference>>> getActiveReferenceColors() async =>
      const Right<Failure, List<ProductColorReference>>([]);

  @override
  Future<Either<Failure, Set<int>>> getColorIdsUsedByVariants(int productId) async =>
      const Right<Failure, Set<int>>({});
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('color cards render across width, direction, and theme matrix', (tester) async {
    const widths = [360.0, 600.0, 900.0, 1200.0];
    const directions = [TextDirection.ltr, TextDirection.rtl];
    final themes = [AppTheme.light(), AppTheme.dark()];

    for (final width in widths) {
      for (final direction in directions) {
        for (final theme in themes) {
          setScreenSize(tester, Size(width, 900));
          debugPrint('[P5 responsive] before sl.reset width=$width direction=$direction');
          await sl.reset();
          debugPrint('[P5 responsive] after sl.reset');
          final hub = ProductPreviewHub();
          final repository = _ColorRepository();
          sl.registerFactoryParam<ProductColorsCubit, int, ProductPreviewHub>(
            (productId, previewHub) => ProductColorsCubit(
              productId: productId,
              getProductColors: GetProductColorsUseCase(repository),
              getReferences: GetActiveReferenceColorsUseCase(repository),
              getUsedColors: GetColorIdsUsedByVariantsUseCase(repository),
              previewHub: previewHub,
            ),
          );
          final scope = ProductDetailsScope(
            productId: 7,
            readOnly: false,
            canManage: true,
            registry: ProductDraftRegistry(),
          );

          debugPrint('[P5 responsive] before pumpWidget');
          await tester.pumpWidget(
            buildTestApp(
              theme: theme,
              direction: direction,
              locale: const Locale('en'),
              home: RepositoryProvider<ProductPreviewHub>.value(
                value: hub,
                child: Scaffold(
                  body: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: ColorPaletteBlock(scope: scope),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          debugPrint('[P5 responsive] after first pump');
          await tester.pump(const Duration(milliseconds: 500));
          debugPrint('[P5 responsive] after 500ms pump');

          expect(
            find.text('Very long product color composition name for responsive layout'),
            findsOneWidget,
            reason: 'width=$width direction=$direction theme=$theme',
          );
          expect(tester.takeException(), isNull);

          debugPrint('[P5 responsive] before widget teardown');
          await tester.pumpWidget(const SizedBox.shrink());
          debugPrint('[P5 responsive] after widget teardown');
          final cubit = scope.loadedSections.whereType<ProductColorsCubit>().single;
          debugPrint('[P5 responsive] before cubit.close');
          await cubit.close();
          debugPrint('[P5 responsive] after cubit.close');
          debugPrint('[P5 responsive] before hub.close');
          await hub.close();
          debugPrint('[P5 responsive] after hub.close');
          await Future<void>.delayed(Duration.zero);
          debugPrint('[P5 responsive] before final sl.reset');
          await sl.reset();
          debugPrint('[P5 responsive] after final sl.reset');
        }
      }
    }
  });
}
