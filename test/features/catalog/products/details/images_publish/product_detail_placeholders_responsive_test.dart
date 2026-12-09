import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image_upload/app_image_upload_field.dart';
import '../images/image_test_fakes.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final width in const [390.0, 768.0, 1366.0]) {
      for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
        for (final dark in [false, true]) {
          testWidgets(
            'image and review blocks fit width=$width locale=$locale direction=$direction dark=$dark',
            (tester) async {
              useTranslations(locale);
              final hub = ProductPreviewHub();
              final snapshots = ProductPreviewSnapshotStore(hub);
              final scope = ProductDetailsScope(
                productId: 71,
                readOnly: true,
                canManage: false,
                registry: ProductDraftRegistry(),
                previewHub: hub,
              );
              setScreenSize(tester, Size(width, 900));
              await tester.pumpWidget(
                buildTestApp(
                  direction: direction,
                  theme: dark ? AppTheme.dark() : AppTheme.light(),
                  home: RepositoryProvider<ProductPreviewSnapshotStore>.value(
                    value: snapshots,
                    child: Scaffold(
                      body: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ImagesBlock(
                              scope: scope,
                              api: ImageTestApi(),
                              cleanup: ImageTestCleanup(),
                            ),
                            const ReviewBlock(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
              await tester.pump(const Duration(milliseconds: 100));

            expect(find.byType(ImagesBlock), findsOneWidget);
            expect(find.byType(ReviewBlock), findsOneWidget);
            expect(find.byType(AppImageUploadField), findsNothing);
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await Future<void>.delayed(Duration.zero);
            await snapshots.close();
            await hub.close();
            },
          );
        }
      }
    }
  }
  testWidgets('temporary colors show a translated disabled image-upload reason', (tester) async {
    useTranslations(const Locale('en'));
    final hub = ProductPreviewHub();
    final snapshots = ProductPreviewSnapshotStore(hub);
    hub.publish(
      ColorsPreviewSlice([
        {
          'key': 'temp:71-1',
          'id': null,
          'temp_id': '71-1',
          'name': 'Red',
        },
      ]),
    );
    await Future<void>.delayed(Duration.zero);
    final scope = ProductDetailsScope(
      productId: 71,
      readOnly: false,
      canManage: true,
      registry: ProductDraftRegistry(),
      previewHub: hub,
    );

    await tester.pumpWidget(
      buildTestApp(
        locale: const Locale('en'),
        direction: TextDirection.ltr,
        home: RepositoryProvider<ProductPreviewSnapshotStore>.value(
          value: snapshots,
          child: Scaffold(
            body: SingleChildScrollView(
              child: ImagesBlock(
                scope: scope,
                api: ImageTestApi(),
                cleanup: ImageTestCleanup(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      find.text('Save the product first to add images for this color.'),
      findsOneWidget,
    );
    // The only upload field is for product images; no color upload control
    // is rendered for a temp color.
    expect(find.byType(AppImageUploadField), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await Future<void>.delayed(Duration.zero);
    await snapshots.close();
    await hub.close();
  });

}
