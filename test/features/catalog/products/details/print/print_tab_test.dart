import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/features/print_templates/presentation/print_settings_screen.dart';
import 'package:accounting_software/app/features/print_templates/presentation/cubit/printer_settings_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/presentation/print_tab.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/presentation/print_tab_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_loader.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_selection.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/actions/pricing_price_cards_print_action.dart';
import '../../../../../helpers/localized_app.dart';
import '../../../../../core/platform/print/print_test_fakes.dart';
import 'product_print_fakes.dart';

class _Pricing extends Cubit<ProductPricingState> {
  _Pricing([ProductPricingState? state])
    : super(
        state ??
            const ProductPricingState(
              variants: [
                ProductVariantPricing(
                  variantId: 1,
                  sku: 'SKU-1',
                  isActive: true,
                  quantityOnHand: null,
                  hasFuturePrice: false,
                  priceSource: 'none',
                ),
              ],
            ),
      );
}

void main() {
  late FakeProductPrintRepository source;
  late PrintDocumentService service;
  late ProductPrintLoader loader;
  late PrintTemplateRepository templates;
  setUp(() async {
    final access = await printAccess(const [Permission('catalog.manage')]);
    sl.registerSingleton<AccessCubit>(access, dispose: (c) => c.close());
    source = FakeProductPrintRepository(printFixture());
    loader = ProductPrintLoader(repository: source, access: access);
    final storage = PrintTestStorage();
    templates = CompositePrintTemplateRepository(
      cache: LocalPrintTemplateCache(storage),
    );
    final system = FakeSystemPrintTransport();
    final serial = FakeSerialGateway();
    if (!sl.isRegistered<PrinterDeviceCatalog>()) {
      sl.registerSingleton<PrinterDeviceCatalog>(
        PrinterDeviceCatalog(
          systemTransport: system,
          serialTransport: serial,
          webSerialTransport: const WebSerialPrintTransport(),
        ),
      );
    }
    service = testPrintService(
      settingsStore: PrinterSettingsStore(storage),
      system: system,
      serial: serial,
    );
    sl.registerSingleton(loader);
    sl.registerSingleton(templates);
    sl.registerSingleton(service);
  });
  tearDown(() => sl.reset());
  testWidgets(
    'price cards opens the panel with the chosen rows and price list, then sends',
    (tester) async {
      useTranslations(const Locale('en'));
      setScreenSize(tester, const Size(1440, 900));
      final data = ProductPrintData.fromJson({
        'currencies': [
          {'id': 1, 'code': 'USD', 'decimal_places': 2},
        ],
        'items': [
          {
            'variant_id': 1,
            'sku': 'SKU-1',
            'product': {'name': 'Shirt'},
            'barcodes': [
              {
                'barcode': '123456',
                'barcode_type': 'CODE128',
                'is_primary': true,
              },
            ],
            'prices': [
              {
                'price_list_id': 20,
                'status': 'ok',
                'values': [
                  {'currency_id': 1, 'status': 'ok', 'amount': '10.00'},
                ],
              },
            ],
          },
        ],
      });
      final source = FakeProductPrintRepository(data);
      await sl.unregister<ProductPrintLoader>();
      sl.registerSingleton(
        ProductPrintLoader(repository: source, access: sl<AccessCubit>()),
      );
      const official = ProductPricingPriceList(
        id: 20,
        name: 'Official',
        currencyId: 1,
        currencyCode: 'USD',
        currencyName: 'US dollar',
        priceType: 'retail',
        isDefault: true,
        isActive: true,
      );
      final pricing = _Pricing(
        const ProductPricingState(
          priceLists: [official],
          selectedPriceList: official,
          variants: [
            ProductVariantPricing(
              variantId: 1,
              sku: 'SKU-1',
              isActive: true,
              quantityOnHand: null,
              hasFuturePrice: false,
              priceSource: 'manual',
            ),
          ],
        ),
      );
      final controller = SalesUnitsViewController(
        initialTab: SalesUnitsTab.price,
      );
      final scope = ProductDetailsScope(
        productId: 42,
        readOnly: false,
        canManage: true,
        registry: ProductDraftRegistry(),
        salesUnitsViewController: controller,
      );
      addTearDown(pricing.close);
      addTearDown(scope.dispose);
      final showPrint = ValueNotifier(false);
      addTearDown(showPrint.dispose);
      scope.onNavigate = (_) {
        controller.setTab(SalesUnitsTab.print, canViewCosts: false);
        showPrint.value = true;
      };
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: Stack(
              children: [
                ValueListenableBuilder<bool>(
                  valueListenable: showPrint,
                  builder: (context, visible, _) => visible
                      ? PrintTab(scope: scope, obtainPricing: () => pricing)
                      : PricingPriceCardsPrintAction.inline(
                          context,
                          scope: scope,
                          state: pricing.state,
                        ),
                ),
                ValueListenableBuilder<WidgetBuilder?>(
                  valueListenable: scope.desktopSidePanel,
                  builder: (context, panel, _) => panel == null
                      ? const SizedBox.shrink()
                      : Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: SizedBox(
                            width: 440,
                            child: Builder(builder: panel),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Print price cards'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(controller.state.selectedRowKeys, {'id:1'});
      expect(source.requested, [1]);
      expect(source.selection?.priceListIds, [20]);
      expect(scope.desktopSidePanel.value, isNotNull);
      final print = find.text('Print (1)');
      await tester.runAsync(() async {
        final deadline = DateTime.now().add(const Duration(seconds: 5));
        while (DateTime.now().isBefore(deadline)) {
          await tester.pump();
          if (print.evaluate().isNotEmpty &&
              tester
                      .widget<AppButton>(
                        find
                            .ancestor(
                              of: print,
                              matching: find.byType(AppButton),
                            )
                            .first,
                      )
                      .onPressed !=
                  null) {
            break;
          }
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        await tester.tap(print);
        final system = service.systemTransport as FakeSystemPrintTransport;
        while (system.dialogCalls == 0 && DateTime.now().isBefore(deadline)) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        expect(system.dialogCalls, 1);
      });
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'a valid saved SKU previews then opens the system dialog via fake transport',
    (tester) async {
      final fixture = ProductPrintData(
        generatedAt: null,
        priceAt: null,
        currencies: const [],
        priceLists: const [],
        missingVariantIds: const [],
        items: const [
          ProductPrintItem({
            'variant_id': 1,
            'sku': 'A1',
            'barcodes': [
              {
                'barcode': '1234',
                'barcode_type': 'CODE128',
                'is_primary': true,
              },
            ],
          }),
        ],
      );
      final tab = PrintTabCubit(
        ProductPrintLoader(
          repository: FakeProductPrintRepository(fixture),
          access: sl<AccessCubit>(),
        ),
        templates,
        service,
      );
      addTearDown(tab.close);
      await tester.runAsync(() async {
        await tab.start(PrintTemplateKind.label);
        await tab.refresh(ids: [1]);
        await tab.stream
            .firstWhere((s) => !s.busy)
            .timeout(const Duration(seconds: 10));
        expect(tab.state.readiness(1), K.ready);
        expect(tab.state.preview?.pages, hasLength(1));
        expect(tab.state.canPrint, isTrue);
        await tab.send();
        expect(tab.state.outcome, isA<DialogOpened>());
      });
    },
  );
  test(
    'openPrint maps persisted selection to the requested document and price list',
    () {
      final controller = SalesUnitsViewController();
      final scope = ProductDetailsScope(
        productId: 42,
        readOnly: false,
        canManage: true,
        registry: ProductDraftRegistry(),
        salesUnitsViewController: controller,
      );
      addTearDown(scope.dispose);
      ProductDetailsLocation? location;
      scope.onNavigate = (value) => location = value;
      scope.openPrint([1, 1, -1, 2], priceCards: true, priceListId: 7);
      expect(location?.subTab, 'print');
      expect(scope.requestedPrintKind, PrintTemplateKind.priceTag);
      expect(scope.requestedPrintList, 7);
      expect(controller.state.selectedRowKeys, {'id:1', 'id:2'});
      scope.openPrint([2]);
      expect(scope.requestedPrintKind, PrintTemplateKind.label);
      expect(scope.requestedPrintList, isNull);
      expect(scope.printRequestRevision, 2);
      expect(controller.state.selectedRowKeys, {'id:2'});
    },
  );
  test(
    'price readiness uses composition and temporary content does not mutate built-ins',
    () async {
      final cubit = PrintTabCubit(loader, templates, service);
      addTearDown(cubit.close);
      await cubit.start(PrintTemplateKind.priceTag);
      await cubit.refresh(
        ids: [1],
        selection: ProductPrintSelection(priceListIds: [12], currencyIds: [1]),
      );
      expect(cubit.state.readiness(1), K.noPrice);
      final original = cubit.state.template!.template;
      final before = PrintTemplateCodec.encode(original);
      cubit.changeFields({'sku', 'materials'});
      expect(cubit.state.readiness(1), K.ready);
      expect(cubit.state.document?.template.elements.length, 2);
      expect(original.elements, hasLength(6));
      expect(PrintTemplateCodec.encode(original), before);
      expect(cubit.state.document!.template.elements
          .whereType<PrintTextFieldElement>().map((e) => e.fieldId),
          unorderedEquals(['sku', 'materials']));
      expect(source.calls, 1);
    },
  );
  test(
    'ready-only printing skips rows with blocking composition issues',
    () async {
      final fixture = ProductPrintData(
        generatedAt: null,
        priceAt: null,
        currencies: const [],
        priceLists: const [],
        missingVariantIds: const [],
        items: const [
          ProductPrintItem({
            'variant_id': 1,
            'sku': 'A1',
            'barcodes': [
              {
                'barcode': '1234',
                'barcode_type': 'CODE128',
                'is_primary': true,
              },
            ],
          }),
          ProductPrintItem({'variant_id': 2, 'sku': 'A2'}),
        ],
      );
      final cubit = PrintTabCubit(
        ProductPrintLoader(
          repository: FakeProductPrintRepository(fixture),
          access: sl<AccessCubit>(),
        ),
        templates,
        service,
      );
      addTearDown(cubit.close);
      await cubit.start(PrintTemplateKind.label);
      await cubit.refresh(ids: [1, 2]);
      await cubit.stream.firstWhere((state) => !state.busy);
      expect(cubit.state.readiness(1), K.ready);
      expect(cubit.state.readiness(2), K.noBarcode);
      expect(cubit.state.readyVariantIds, [1]);
      expect(cubit.state.canPrintReady, isTrue);
      await cubit.sendReadyOnly();
      expect(cubit.state.outcome, isA<DialogOpened>());
    },
  );

  test(
    'content changes do not refetch or request prices without permissions',
    () async {
      final access = await printAccess(const []);
      addTearDown(access.close);
      final cubit = PrintTabCubit(
        ProductPrintLoader(repository: source, access: access),
        templates,
        service,
      );
      addTearDown(cubit.close);
      await cubit.start(PrintTemplateKind.sheet);
      await cubit.refresh(
        ids: [1],
        selection: ProductPrintSelection(priceListIds: [2], currencyIds: [4]),
      );
      await cubit.refresh(
        selection: ProductPrintSelection(sizeMode: ProductPrintSizeMode.code),
      );
      expect(source.selection?.priceListIds, isEmpty);
      expect(source.selection?.currencyIds, isEmpty);
      expect(source.calls, 1);
    },
  );
  test(
    'selected data is cached for local content, copies and template changes',
    () async {
      final cubit = PrintTabCubit(loader, templates, service);
      addTearDown(cubit.close);
      await cubit.start(PrintTemplateKind.label);
      expect(source.calls, 0);
      await cubit.refresh(ids: [1, 2, 99]);
      expect(source.requested, [1, 2, 99]);
      expect(cubit.state.readiness(1), K.noBarcode);
      expect(cubit.state.readiness(2), K.inactive);
      expect(cubit.state.readiness(99), K.missing);
      await cubit.refresh(
        selection: ProductPrintSelection(
          colorMode: ProductPrintColorMode.parts,
        ),
      );
      cubit.setCopies([1], 3);
      expect(cubit.state.document?.records.length, 3);
      expect(cubit.state.sourceId(0), 1);
      expect(source.calls, 1);
      await cubit.refresh(
        selection: ProductPrintSelection(priceListIds: [4], currencyIds: [2]),
      );
      expect(source.calls, 2);
      await cubit.refresh(ids: []);
      expect(cubit.state.document, isNull);
      expect(cubit.state.canPrint, isFalse);
    },
  );
  test('all outcomes have distinct messages', () {
    expect(
      [
        const Sent(),
        const DialogOpened(),
        const Cancelled(),
        const Blocked([]),
        const Unsupported('test'),
        Failed(PrintFailureKind.unknown, StateError('test')),
      ].map(printOutcomeMessage),
      [K.sent, K.dialog, K.cancelled, K.blocked, K.unsupported, K.failed],
    );
  });
  for (final width in [390.0, 800.0, 1366.0]) {
    for (final lang in ['ar', 'en']) {
      testWidgets('print table and panel $width $lang', (tester) async {
        final locale = Locale(lang);
        useTranslations(locale);
        await tester.binding.setSurfaceSize(Size(width, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final view = SalesUnitsViewController(initialTab: SalesUnitsTab.print);
        final scope = ProductDetailsScope(
          productId: 42,
          readOnly: false,
          canManage: true,
          registry: ProductDraftRegistry(),
          salesUnitsViewController: view,
        );
        addTearDown(scope.dispose);
        final pricing = _Pricing();
        addTearDown(pricing.close);
        await tester.pumpWidget(
          buildTestApp(
            locale: locale,
            direction: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
            home: Scaffold(
              body: Stack(
                children: [
                  SingleChildScrollView(
                    child: PrintTab(scope: scope, obtainPricing: () => pricing),
                  ),
                  ValueListenableBuilder<WidgetBuilder?>(
                    valueListenable: scope.desktopSidePanel,
                    builder: (context, panel, _) => panel == null
                        ? const SizedBox.shrink()
                        : Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: SizedBox(
                              width: 360,
                              child: Builder(builder: panel),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(scope.salesUnitsPanelOpeners[SalesUnitsTab.print], isNotNull);
        scope.salesUnitsPanelOpeners[SalesUnitsTab.print]?.call(null);
        await tester.pumpAndSettle();
        expect(
          find.text(lang == 'ar' ? K.template.ar : K.template.en),
          findsWidgets,
        );
        expect(find.text(lang == 'ar' ? K.save.ar : K.save.en), findsNothing);
        expect(source.calls, 0);
        view.setSelectedRowKeys({'id:1'});
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(source.requested, [1]);
        expect(view.state.selectedRowKeys, {'id:1'});
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
  testWidgets('settings persist per device and reset the selected role', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    final app = buildTestApp(
      locale: const Locale('en'),
      home: BlocProvider<PrinterSettingsCubit>(
        create: (_) => PrinterSettingsCubit(
          loadDevices: sl<PrinterDeviceCatalog>().load,
          service: service,
        )..load(),
        child: const Scaffold(body: PrintSettingsScreen()),
      ),
    );
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    final save = find.text(K.apply.en);
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(
      (await service.settingsStore.read(PrinterRole.label))?.dpi,
      PrinterRoleSettings.defaultDpi,
    );
    final reset = find.text(K.reset.en);
    await tester.ensureVisible(reset);
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(await service.settingsStore.read(PrinterRole.label), isNull);
  });
}
