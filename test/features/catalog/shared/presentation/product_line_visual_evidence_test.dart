import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_task_keys.dart';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_host.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/product_grid_expansion_panel.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/product_identity.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/allowed_price_list.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_rollup_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_variant_facts_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_scope.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_profile.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_variant_matrix.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_module.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_price_keys.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_price_panel.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_price_preview.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_task_tabs.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/catalog_entity_picker_field.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/localized_app.dart';

class _Pricing extends Fake implements ProductPricingRepository {
  @override
  Future<Either<Failure, List<ProductPricingCurrency>>> getCurrencies() async =>
      const Right([
        ProductPricingCurrency(id: 1, label: 'Dollar', code: 'USD', isActive: true),
      ]);
}

class _Facts extends Fake implements ProductVariantFactsRepository {
  @override
  Future<Either<Failure, Map<int, ProductVariantFacts>>> load(
    int productId, {
    required int? branchId,
    int? priceListId,
  }) async => Right(_facts);
}

const _model = Product(
  id: 1, name: 'Coastal set', modelCode: 'CS-01',
  status: ProductStatus.published, variantCount: 2,
);

final _context = ProductContext(
  id: 1, name: _model.name, modelCode: _model.modelCode,
  status: 'published', activeCount: 2, inactiveCount: 0,
  colors: const [ProductContextDimension(id: 2, name: 'Ink', count: 2)],
  sizes: const [
    ProductContextDimension(id: 3, name: 'XL', count: 1),
    ProductContextDimension(id: 4, name: 'L', count: 1),
  ],
  variants: const [
    ProductContextVariant(id: 5, sku: 'CS-INK-XL', active: true, colorId: 2, sizeId: 3),
    ProductContextVariant(id: 6, sku: 'CS-INK-L', active: true, colorId: 2, sizeId: 4),
  ],
);

final _facts = {
  5: ProductVariantFacts(price: Decimal.fromInt(30), priceCurrencyId: 1, priceCurrencyCode: 'USD', quantity: Decimal.fromInt(9)),
  6: ProductVariantFacts(price: Decimal.fromInt(35), priceCurrencyId: 1, priceCurrencyCode: 'USD', quantity: Decimal.fromInt(4)),
};

final _rollups = [
  ProductRollup(productId: 1, measure: ProductRollupMeasure.price,
    distinctCount: 2, missingCount: 0, variantCount: 2, outOfStockCount: 0,
    minimum: Decimal.fromInt(30), maximum: Decimal.fromInt(35), currencyId: 1, currencyCode: 'USD'),
  ProductRollup(productId: 1, measure: ProductRollupMeasure.quantity,
    distinctCount: 2, missingCount: 0, variantCount: 2, outOfStockCount: 0,
    total: Decimal.fromInt(13)),
];

const _captureKey = ValueKey('product-line-evidence');

Future<void> _capture(WidgetTester tester, String name) async {
  // Real raster of fixture widgets; no golden baseline or live business data.
  if (Platform.environment['CI'] != 'true') return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_captureKey),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final directory = Directory('product-line-evidence')..createSync(recursive: true);
      await File('${directory.path}/$name.png').writeAsBytes(
        data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
    } finally {
      image.dispose();
    }
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    // The default widget-test font is Ahem, so load the app's own fonts.
    final sans = FontLoader('IBMPlexSansArabic');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      sans.addFont(rootBundle.load(
        'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-$weight.ttf',
      ));
    }
    await sans.load();
    await (FontLoader('IBMPlexMono')..addFont(rootBundle.load(
      'assets/fonts/IBM_Plex_Mono/IBMPlexMono-Regular.ttf',
    ))).load();
  });

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('selected matrix and priced panel $width $direction $dark', (tester) async {
          final locale = Locale(direction == TextDirection.rtl ? 'ar' : 'en');
          useTranslations(locale);
          setScreenSize(tester, Size(width, 900));
          final capture = !dark && direction == TextDirection.rtl &&
              (width == 360 || width == 1200);
          final name = width.toInt().toString();
          Widget app(Widget body) => RepaintBoundary(
            key: _captureKey,
            child: buildTestApp(
              locale: locale, direction: direction,
              theme: dark ? AppTheme.dark() : AppTheme.light(),
              home: Scaffold(body: body),
            ),
          );
          Set<int>? opened;
          var docked = false;
          BuildContext? sheetContext;
          await tester.pumpWidget(app(StatefulBuilder(builder: (context, update) {
            Widget panel(VoidCallback close) => ProductGridExpansionPanel(
              product: _model, onClose: close,
              child: ProductVariantMatrix(
                product: _context, facts: _facts, actionFor: (_, _) => null,
                onEditPrice: (ids) => opened = ids,
              ),
            );
            return WorkPanelHost(
              content: ListView(children: [
                AppCard(child: ProductLine(
                  profile: ProductLineProfile.catalog,
                  identity: const ProductIdentity(_model),
                  rollups: _rollups, onToggle: () {
                    if (WorkPanelHost.canDock(context, width)) {
                      update(() => docked = !docked);
                    } else {
                      WorkPanelHost.showSheet<void>(context, builder: (context) {
                        sheetContext = context;
                        return panel(() => Navigator.of(context).pop());
                      });
                    }
                  },
                )),
              ]),
              panel: docked ? panel(() => update(() => docked = false)) : null,
            );
          })));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (capture) await _capture(tester, 'list-$name');

          await tester.tap(find.byTooltip(
            direction == TextDirection.rtl ? 'عرض المتغيرات' : 'Show variants',
          ));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Ink'));
          await tester.pumpAndSettle();
          expect(find.byType(Scrollable), findsWidgets);
          expect(tester.takeException(), isNull);
          if (capture) await _capture(tester, 'expanded-$name');
          await tester.tap(find.text(direction == TextDirection.rtl ? 'تعديل السعر' : 'Edit price'));
          expect(opened, {5, 6});
          if (sheetContext != null) {
            Navigator.of(sheetContext!).pop();
            await tester.pumpAndSettle();
          }

          final controller = WorkPanelController<VariantScope<int>>();
          addTearDown(controller.dispose);
          final scope = Variants<int>(opened!);
          controller.open('price', 1, scope, WorkPanelMode.action);
          controller.toggleMaximized();
          await tester.pumpWidget(app(ProductPricePanel(
            request: ProductModuleRequest(
              product: _context, initialScope: scope, readOnly: false,
              controller: controller, invalidate: () {}, onClose: () {},
              header: (busy) => ProductTaskTabs(
                product: _context, ids: const ['cost', 'price', 'history'],
                actions: const {
                  'preview': ProductTaskKeys.preview,
                  'cost': ProductTaskKeys.accountingCost,
                  'price': ProductTaskKeys.price,
                  'quantity': ProductTaskKeys.quantity,
                  'barcode': ProductTaskKeys.barcode,
                  'history': ProductTaskKeys.history,
                },
                selected: 'price', revision: 0, busy: busy, onChanged: (_) {},
              ),
            ),
            pricing: _Pricing(), facts: _Facts(), branchId: () => 1,
            lists: const [AllowedPriceList(
              id: 2, name: 'Retail', code: 'R', currencyId: 1, isDefault: true,
            )],
          )));
          await tester.pumpAndSettle();
          final picker = tester.widget<CatalogEntityPickerField<int>>(
            find.byWidgetPredicate((widget) => widget is CatalogEntityPickerField<int> &&
                widget.label == (direction == TextDirection.rtl
                    ? ProductPriceKeys.list.ar : ProductPriceKeys.list.en)),
          );
          picker.onChanged([2]);
          await tester.pumpAndSettle();
          final field = tester.widget<AppTextField>(find.byWidgetPredicate(
            (widget) => widget is AppTextField && widget.labelKey == ProductPriceKeys.amount,
          ));
          field.controller.text = '40';
          field.onChanged!('40');
          await tester.pumpAndSettle();
          final preview = tester.widget<AppButton>(find.byWidgetPredicate(
            (widget) => widget is AppButton && widget.labelKey == ProductPriceKeys.preview,
          ));
          preview.onPressed!();
          await tester.pumpAndSettle();
          expect(find.byType(ProductPricePreviewTable), findsOneWidget);
          expect(tester.takeException(), isNull);
          if (capture) await _capture(tester, 'work-panel-$name');
        });
      }
    }
  }
}
