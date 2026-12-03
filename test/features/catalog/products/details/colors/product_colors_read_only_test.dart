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
  Future<Either<Failure, List<ProductColor>>> getProductColors(int productId) async =>
      Right([
        const ProductColor(
          id: 4,
          name: 'Navy and white',
          sortOrder: 0,
          parts: [
            ProductColorPart(components: [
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
            ]),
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

  testWidgets('archived read-only product hides color edit, remove, and add actions', (tester) async {
    setScreenSize(tester, const Size(900, 900));
    debugPrint('[P5 read-only] before initial sl.reset');
    debugPrint('[P5 read-only] before final sl.reset');
    await sl.reset();
    debugPrint('[P5 read-only] after final sl.reset');
    debugPrint('[P5 read-only] after initial sl.reset');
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
    final scope = ProductDetailsScope(
      productId: 7,
      readOnly: true,
      canManage: true,
      registry: ProductDraftRegistry(),
    );

    debugPrint('[P5 read-only] before pumpWidget');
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
    debugPrint('[P5 read-only] after first pump');
    await tester.pump(const Duration(milliseconds: 500));
    debugPrint('[P5 read-only] after 500ms pump');

    expect(find.text('Edit'), findsNothing);
    expect(find.text('Remove'), findsNothing);
    expect(find.text('Simple color'), findsNothing);
    expect(find.text('Composite color'), findsNothing);
    expect(tester.takeException(), isNull);

    debugPrint('[P5 read-only] before widget teardown');
    await tester.pumpWidget(const SizedBox.shrink());
    debugPrint('[P5 read-only] after widget teardown');
    final cubit = scope.loadedSections.whereType<ProductColorsCubit>().single;
    debugPrint('[P5 read-only] before cubit.close');
    await cubit.close();
    debugPrint('[P5 read-only] after cubit.close');
    debugPrint('[P5 read-only] before hub.close');
    await hub.close();
    debugPrint('[P5 read-only] after hub.close');
    await Future<void>.delayed(Duration.zero);
    await sl.reset();
  });
}
