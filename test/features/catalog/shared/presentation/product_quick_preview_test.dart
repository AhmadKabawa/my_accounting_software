import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/entities/product_color.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/repositories/product_color_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/domain/entities/product_image_entry.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/domain/repositories/product_images_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/domain/entities/product_preview_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/widgets/product_preview_gallery.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_preview_module_di.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_scope.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_module.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_preview_module.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_task_screen.dart';
import '../../../../helpers/localized_app.dart';

class _Access extends Mock implements AccessCubit {}
class _Context extends Mock implements ProductContextRepository {}
class _Colors extends Mock implements ProductColorRepository {}
class _Images extends Mock implements ProductImagesRepository {}

ProductContext _product() => ProductContext(
  id: 7,
  name: 'Test model',
  modelCode: 'M1',
  status: 'draft',
  activeCount: 0,
  inactiveCount: 0,
  colors: const [ProductContextDimension(id: 4, name: 'Navy', count: 0)],
  sizes: const [ProductContextDimension(id: 9, name: 'M', count: 0)],
  variants: const [],
);

void main() {
  test('loads product and color image metadata in batches', () async {
    final context = _Context();
    final colors = _Colors();
    final images = _Images();
    when(() => context.get(7)).thenAnswer((_) async => Right(_product()));
    when(() => colors.getProductColors(7)).thenAnswer(
      (_) async => const Right([
        ProductColor(id: 4, name: 'Navy', sortOrder: 0, parts: []),
      ]),
    );
    when(() => images.loadProductImages(7)).thenAnswer(
      (_) async => const Right([
        ProductImageEntry(
          storagePath: 'https://example.com/front.png',
          imageType: 'front',
          isPrimary: true,
        ),
      ]),
    );
    when(() => images.loadColorImages([4])).thenAnswer(
      (_) async => const Right([
        ProductImageEntry(
          productColorId: 4,
          storagePath: 'https://example.com/navy.png',
        ),
      ]),
    );
    final result = await loadQuickProductPreview(
      7, context: context, colors: colors, images: images,
    );
    final data = result.getOrElse(() => throw StateError('Expected preview'));
    expect(data.productImages.single.url, 'https://example.com/front.png');
    expect(data.colors.single.images.single.url, 'https://example.com/navy.png');
    expect(data.sizeLabels, ['M']);
    expect(data.price, isNull);
    verify(() => images.loadProductImages(7)).called(1);
    verify(() => images.loadColorImages([4])).called(1);
    verifyNoMoreInteractions(images);
  });

  test('denied context does not request image or color data', () async {
    final context = _Context();
    final colors = _Colors();
    final images = _Images();
    when(() => context.get(7)).thenAnswer(
      (_) async => const Left(PermissionFailure()),
    );
    final result = await loadQuickProductPreview(
      7, context: context, colors: colors, images: images,
    );
    expect(result.isLeft(), isTrue);
    verifyZeroInteractions(colors);
    verifyZeroInteractions(images);
  });

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('visual quick preview: $width $direction dark=$dark', (
          tester,
        ) async {
          setScreenSize(tester, Size(width, 900));
          final locale = direction == TextDirection.rtl
              ? const Locale('ar')
              : const Locale('en');
          useTranslations(locale);
          final access = _Access();
          final context = _Context();
          when(() => access.state).thenReturn(const AccessState());
          when(() => access.stream).thenAnswer((_) => const Stream.empty());
          when(() => context.get(7)).thenAnswer((_) async => Right(_product()));
          const productImage = ProductPreviewImage(
            url: null, type: ProductPreviewImageType.front,
          );
          const colorImage = ProductPreviewImage(
            url: null, type: ProductPreviewImageType.detail,
          );
          var loads = 0;
          final registry = ProductModuleRegistry();
          registerProductPreviewModule(
            registry,
            loadPreview: (_) async {
              loads++;
              return const Right(ProductPreviewData(
                name: 'Test model',
                status: ProductStatus.draft,
                productImages: [productImage],
                colors: [
                  ProductPreviewColor(
                    key: 'id:4',
                    name: 'Navy',
                    images: [colorImage],
                  ),
                ],
                sizeLabels: ['M'],
                hasColorsSnapshot: true,
                hasSizesSnapshot: true,
              ));
            },
          );
          final module = registry.visible((_) => true).single;
          when(() => access.can(module.view)).thenReturn(true);
          expect(loads, 0);
          await tester.pumpWidget(
            buildTestApp(
              locale: locale,
              direction: direction,
              theme: dark ? AppTheme.dark() : AppTheme.light(),
              home: Scaffold(
                body: ProductTaskScreen(
                  productId: 7,
                  module: module,
                  registry: registry,
                  access: access,
                  repository: context,
                  initialScope: const WholeProduct<int>(),
                  onClose: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(loads, 1);
          expect(find.text('Test model'), findsOneWidget);
          expect(find.text('M'), findsOneWidget);
          expect(
            tester.widget<ProductPreviewGallery>(
              find.byType(ProductPreviewGallery),
            ).images,
            [productImage],
          );
          await tester.ensureVisible(find.text('Navy'));
          await tester.tap(find.text('Navy'));
          await tester.pumpAndSettle();
          expect(
            tester.widget<ProductPreviewGallery>(
              find.byType(ProductPreviewGallery),
            ).images,
            [colorImage],
          );
          expect(loads, 1);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
