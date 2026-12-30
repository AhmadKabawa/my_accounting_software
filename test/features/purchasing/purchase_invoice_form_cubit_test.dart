import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_task_launcher.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_form.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/form/purchase_basket_product_line.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchase_entry_keys.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_action_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/pos_layout/pos_layout.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/routing/purchase_invoices_go_routes.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/routing/purchase_invoices_routes.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/form/purchase_form_header.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/form/purchase_product_picker.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/form/purchase_entry_dialog.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_entry_line.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_supplier_defaults.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/approved_exchange_rate.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoices_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_form_cubit.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_form_stash.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_form_state.dart';

import '../../core/platform/scan/fake_scan_service.dart';
import '../../helpers/localized_app.dart';
import '../../helpers/product_line_evidence.dart';

class _LayoutAccess implements AccessRepository {
  _LayoutAccess({this.catalogManage = false});

  final bool catalogManage;

  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async =>
      Right(_access(catalogManage: catalogManage));
}

class _LayoutReferences extends _References {
  @override
  Future<Either<Failure, PaginatedResult<PurchaseProductOption>>> products({
    required String search,
    required int page,
    Set<int> brandIds = const {},
    Set<int> typeIds = const {},
  }) async => const Right(
    PaginatedResult(
      items: [
        PurchaseProductOption(id: 81, name: 'Cotton shirt', modelCode: 'CT-81'),
        PurchaseProductOption(id: 82, name: 'Denim jacket', modelCode: 'DJ-82'),
        PurchaseProductOption(id: 83, name: 'Linen trousers', modelCode: 'LT-83'),
      ],
      totalCount: 3,
      currentPage: 1,
      totalPages: 1,
    ),
  );

  @override
  Future<Either<Failure, PaginatedResult<PurchaseSupplierOption>>> suppliers({
    required String search,
    required int page,
    Set<int> currencyIds = const {},
    bool includeInactive = false,
  }) async => const Right(
    PaginatedResult(items: [], totalCount: 0, currentPage: 1, totalPages: 1),
  );

  @override
  Future<Either<Failure, PaginatedResult<PurchaseCurrencyOption>>> currencies({
    required String search,
    required int page,
  }) async => (await baseCurrency()).map(
    (currency) => PaginatedResult(
      items: [currency],
      totalCount: 1,
      currentPage: 1,
      totalPages: 1,
    ),
  );

  @override
  Future<Either<Failure, PurchaseProductFilters>> productFilters() async =>
      const Right((
        brands: [PurchaseFilterOption(1, 'Studio')],
        types: [PurchaseFilterOption(2, 'Shirts')],
      ));

  @override
  Future<Either<Failure, PurchaseProductOption>> product(int id) async =>
      Right(PurchaseProductOption(id: id, name: 'Scanned product'));

  @override
  Future<Either<Failure, PurchaseVariantOption>> variantForBarcode(
    String code,
  ) async =>
      const Right(PurchaseVariantOption(id: 80, productId: 81, sku: '080'));
}

class _RetryReferences extends _LayoutReferences {
  bool failed = false;

  @override
  Future<Either<Failure, PaginatedResult<PurchaseVariantOption>>> variants({
    required String search,
    required int page,
    int? productId,
  }) async {
    if (!failed) {
      failed = true;
      return const Left(NetworkFailure());
    }
    return super.variants(search: search, page: page, productId: productId);
  }
}

class _RejectedInvoices extends _Invoices {
  @override
  Future<Either<Failure, PurchaseInvoice>> createDraft(PurchaseInvoiceDraft draft) async =>
      const Left(NetworkFailure());
}

class _DraftTaskLauncher implements ProductTaskLauncher {
  _DraftTaskLauncher({required this.canOpenCost});

  @override
  final bool canOpenCost;
  final requests =
      <({String module, int product, Set<int>? scope, bool readOnly})>[];

  @override
  bool canOpen(String moduleId) =>
      moduleId == 'status' || (moduleId == 'cost' && canOpenCost);

  @override
  Future<void> openCost(
    BuildContext context, {
    required int productId,
    required int variantId,
  }) =>
      open(context, moduleId: 'cost', productId: productId, scope: {variantId});

  @override
  Future<void> open(
    BuildContext context, {
    required String moduleId,
    required int productId,
    Set<int>? scope,
    bool historyOnly = false,
    bool readOnly = false,
  }) async {
    requests.add((
      module: moduleId,
      product: productId,
      scope: scope,
      readOnly: readOnly,
    ));
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Preview panel'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close panel'),
          ),
        ],
      ),
    );
  }
}

class _Invoices extends Fake implements PurchaseInvoicesRepository {
  _Invoices([this.quote, this.failure]);

  final ApprovedExchangeRate? quote;
  final Failure? failure;
  int? requestedBranchId;
  DateTime? requestedRateDate;
  PurchaseInvoice? source;
  PurchaseInvoiceDraft? created;

  @override
  Future<Either<Failure, PurchaseInvoice>> getInvoice(int id) async =>
      source?.id == id ? Right(source!) : const Left(NotFoundFailure());

  @override
  Future<Either<Failure, PurchaseInvoice>> createDraft(
    PurchaseInvoiceDraft draft,
  ) async {
    created = draft;
    return Right(_source(99));
  }

  @override
  Future<Either<Failure, PurchaseSupplierDefaults>> getSupplierDefaults(
    int id,
  ) async => Right(
    PurchaseSupplierDefaults(
      supplierId: id,
      currencyId: null,
      paymentTermsDays: 10,
    ),
  );

  @override
  Future<Either<Failure, ApprovedExchangeRate>> getLatestApprovedRate({
    required int fromCurrencyId,
    required int toCurrencyId,
    required int branchId,
    required DateTime onDate,
  }) async {
    requestedBranchId = branchId;
    requestedRateDate = onDate;
    final error = failure;
    return error == null ? Right(quote!) : Left(error);
  }
}

class _References extends Fake implements PurchaseInvoiceReferenceRepository {
  @override
  Future<Either<Failure, PaginatedResult<PurchaseVariantOption>>> variants({
    required String search,
    required int page,
    int? productId,
  }) async => const Right(
    PaginatedResult(
      items: [PurchaseVariantOption(id: 80, productId: 81, sku: '080')],
      totalCount: 1,
      currentPage: 1,
      totalPages: 1,
    ),
  );

  @override
  Future<Either<Failure, PaginatedResult<PurchaseProductOption>>> products({
    required String search,
    required int page,
    Set<int> brandIds = const {},
    Set<int> typeIds = const {},
  }) async => Right(
    PaginatedResult(
      items: const [],
      totalCount: 0,
      currentPage: page,
      totalPages: 1,
    ),
  );

  @override
  Future<Either<Failure, PurchaseCurrencyOption>> baseCurrency() async => Right(
    PurchaseCurrencyOption(
      id: 1,
      code: 'USD',
      name: 'Dollar',
      isBase: true,
      rounding: MoneyRounding(decimalPlaces: 2),
    ),
  );
}

AccessSnapshot _access({
  bool costs = true,
  bool manualFx = false,
  bool catalogManage = false,
}) =>
    AccessSnapshot(
      userId: 'buyer',
      username: 'buyer',
      email: null,
      isSuperAdmin: false,
      roles: const [],
      permissions: {
        const Permission('purchasing.view'),
        const Permission('purchasing.create'),
        if (costs) const Permission('costs.view'),
        if (catalogManage) const Permission('catalog.manage'),
        if (manualFx) const Permission('fx.rate.manual'),
      },
      branches: const [
        AccessBranch(
          id: 1,
          code: 'B',
          name: 'Branch',
          canView: true,
          canOperate: true,
        ),
      ],
      warehouses: const [
        AccessWarehouse(
          id: 2,
          code: 'W',
          name: 'Receiving',
          type: 'GENERAL',
          branchId: 1,
          isSellable: true,
        ),
      ],
      posTerminals: const [],
    );

PurchaseInvoice _source(int id, {bool editable = false, String? notes}) {
  final amount = Money.parse('50', 2);
  return PurchaseInvoice(
    id: id,
    supplierId: 90,
    branchId: 1,
    currencyId: 2,
    baseCurrencyId: 1,
    exchangeRate: Decimal.parse('0.32'),
    invoiceDate: DateTime(2026, 10, 3),
    dueDate: DateTime(2026, 10, 20),
    invoiceNumber: 'OLD-REFERENCE',
    notes: notes ?? 'old note',
    exchangeRateReason: 'old rate reason',
    subtotal: amount,
    discount: amount,
    tax: amount,
    total: amount,
    totalBase: Money.parse('16', 1),
    status:
        editable ? PurchaseInvoiceStatus.draft : PurchaseInvoiceStatus.posted,
    paymentStatus: PurchaseInvoicePaymentStatus.paid,
    currency: editable
        ? PurchaseCurrencyOption(
            id: 2,
            code: 'EUR',
            name: 'Euro',
            isBase: false,
            rounding: MoneyRounding(decimalPlaces: 2),
          )
        : null,
    items: [
      for (final warehouse in editable ? [2] : [10, 11])
        PurchaseInvoiceItem(
          id: warehouse + 100,
          variantId: 80,
          productId: 81,
          productName: 'Product',
          warehouseId: warehouse,
          quantity: Decimal.parse('1.5'),
          unitCost: amount,
          discount: amount,
          tax: amount,
          totalCost: amount,
          taxRateId: 72,
          notes: 'old line note',
        ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadProductLineRouteEvidenceFonts);
  late PurchaseInvoiceFormStash stash;

  setUp(() => stash = PurchaseInvoiceFormStash());

  PurchaseInvoiceFormCubit build(
    AccessSnapshot access, {
    ApprovedExchangeRate? quote,
    Failure? failure,
  }) => PurchaseInvoiceFormCubit(
    invoices: _Invoices(quote, failure),
    references: _References(),
    stash: stash,
    readAccess: () => access,
    today: () => DateTime(2026, 12, 24),
  );

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final rtl in [false, true]) {
      for (final dark in [false, true]) {
        testWidgets('purchase create route layout $width rtl=$rtl dark=$dark', (
          tester,
        ) async {
          final references = _LayoutReferences();
          final access = AccessCubit(
            getMyAccess: GetMyAccessUseCase(_LayoutAccess()),
          );
          await access.load();
          sl.registerSingleton<PurchaseInvoiceReferenceRepository>(references);
          sl.registerSingleton<ScanService>(FakeScanService());
          sl.registerFactory<PurchaseInvoiceFormCubit>(
            () => PurchaseInvoiceFormCubit(
              invoices: _Invoices(),
              references: references,
              stash: PurchaseInvoiceFormStash(),
              readAccess: () => access.state.snapshot,
            ),
          );
          final router = GoRouter(
            initialLocation: PurchaseInvoicesRoutes.create.path,
            routes: buildPurchaseInvoicesGoRoutes(),
          );
          addTearDown(() async {
            router.dispose();
            await access.close();
            await sl.reset();
          });

          final locale = Locale(rtl ? 'ar' : 'en');
          final evidence = productLineRouteEvidenceCase(
            width,
            rtl: rtl,
            dark: dark,
          );
          useTranslations(locale);
          setScreenSize(tester, Size(width, 900));
          await tester.pumpWidget(
            BlocProvider.value(
              value: access,
              child: RepaintBoundary(
                key: productLineRouteEvidenceKey,
                child: buildTestApp(
                  router: router,
                  locale: locale,
                  direction: rtl ? TextDirection.rtl : TextDirection.ltr,
                  debugShowCheckedModeBanner: evidence == null,
                  theme: dark ? AppTheme.dark() : AppTheme.light(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(PosLayout), findsOneWidget);
          expect(find.byType(FormActionBar), findsOneWidget);
          final frame = tester.widget<PosLayout>(find.byType(PosLayout));
          expect(
            frame.settlementDetails != null,
            width >= PosLayout.wideBreakpoint,
          );
          expect(find.byType(PurchaseProductPicker), findsOneWidget);
          expect(find.text('Cotton shirt'), findsOneWidget);
          expect(find.text('DJ-82'), findsOneWidget);
          if (evidence != null) {
            await captureProductLineEvidence(
              tester,
              'purchase-cashier-$evidence',
            );
          }
          final invoiceFields = find.byType(PurchaseFormHeader);
          if (invoiceFields.evaluate().isEmpty) {
            await tester.scrollUntilVisible(
              invoiceFields,
              200,
              scrollable: find
                  .descendant(
                    of: find.byWidget(frame.cart),
                    matching: find.byWidgetPredicate(
                      (widget) =>
                          widget is Scrollable &&
                          widget.axisDirection == AxisDirection.down,
                    ),
                  )
                  .first,
            );
          }
          expect(invoiceFields, findsOneWidget);

          if (width == 1200 && !rtl && !dark) {
            final scanner = find.descendant(
              of: find.byType(AppScanInput),
              matching: find.byType(EditableText),
            );
            await tester.ensureVisible(scanner);
            await tester.enterText(scanner, '080');
            await tester.testTextInput.receiveAction(TextInputAction.done);
            await tester.pumpAndSettle();
            expect(find.byType(PurchaseEntryDialog), findsOneWidget);
            expect(find.text('Scanned product'), findsOneWidget);
            if (evidence != null) {
              await captureProductLineEvidence(
                tester,
                'purchase-scanned-entry-$evidence',
              );
            }
            final cost = find.byWidgetPredicate(
              (widget) =>
                  widget is AppTextField &&
                  widget.labelKey == PurchasingInvoiceKeys.fillCost,
            );
            await tester.ensureVisible(cost);
            await tester.enterText(cost, '4.50');
            final apply = find.byTooltip(PurchasingInvoiceKeys.fillCost.en);
            await tester.ensureVisible(apply);
            await tester.tap(apply);
            await tester.pumpAndSettle();
            final add = find.text(PurchaseEntryKeys.addToInvoice.en);
            await tester.ensureVisible(add);
            await tester.tap(add);
            await tester.pumpAndSettle();
            final basket = find.byType(PurchaseBasketProductLine);
            expect(basket, findsOneWidget);
            final line = tester
                .widget<PurchaseBasketProductLine>(basket)
                .lines
                .single;
            expect(line.variantId, 80);
            expect(line.unitCost, Decimal.parse('4.50'));
            if (evidence != null) {
              await captureProductLineEvidence(
                tester,
                'purchase-cashier-populated-$evidence',
              );
            }
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  for (final (width, canReadCost) in [(360.0, false), (1200.0, true)]) {
    testWidgets('cashier draft opens read-only product panels at $width', (
      tester,
    ) async {
      const locale = Locale('en');
      useTranslations(locale);
      setScreenSize(tester, Size(width, 900));
      final launcher = _DraftTaskLauncher(canOpenCost: canReadCost);
      final references = _LayoutReferences();
      final currency = (await references.baseCurrency()).getOrElse(
        () => throw StateError('missing test currency'),
      );
      final snapshot = _access();
      final access = AccessCubit(
        getMyAccess: GetMyAccessUseCase(_LayoutAccess()),
      );
      await access.load();
      final restoredLines = [
        for (final id in [80, 81, 82])
          PurchaseFormLine(
            productId: id == 82 ? 0 : 10,
            productName: id == 82 ? 'Unresolved item' : 'Draft product',
            variantLabel: 'Variant $id',
            variantId: id,
            warehouseId: 2,
            quantity: Decimal.one,
            unitCost: Decimal.one,
          ),
      ];
      final stash = PurchaseInvoiceFormStash()
        ..keep(
          snapshot.userId,
          PurchaseInvoiceFormReady(
            baseCurrency: currency,
            dirty: true,
            form: PurchaseInvoiceForm(
              branchId: 1,
              invoiceDate: DateTime(2026),
              warehouseId: 2,
              currency: currency,
              exchangeRate: '1',
              lines: restoredLines,
            ),
          ),
        );
      sl.registerSingleton<PurchaseInvoiceReferenceRepository>(references);
      sl.registerSingleton<ProductTaskLauncher>(launcher);
      sl.registerFactory<PurchaseInvoiceFormCubit>(
        () => PurchaseInvoiceFormCubit(
          invoices: _Invoices(),
          references: references,
          stash: stash,
          readAccess: () => access.state.snapshot,
        ),
      );
      final router = GoRouter(
        initialLocation: PurchaseInvoicesRoutes.create.path,
        routes: buildPurchaseInvoicesGoRoutes(),
      );
      addTearDown(() async {
        router.dispose();
        await access.close();
        await sl.reset();
      });
      await tester.pumpWidget(
        BlocProvider.value(
          value: access,
          child: buildTestApp(
            router: router,
            locale: locale,
            direction: TextDirection.ltr,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final status = find.byTooltip(PurchasingInvoiceKeys.productContext.en);
      final cost = find.byTooltip(PurchasingInvoiceKeys.productCost.en);
      expect(status, findsOneWidget);
      expect(cost, canReadCost ? findsOneWidget : findsNothing);
      expect(launcher.requests, isEmpty);
      for (final action in [status, if (canReadCost) cost]) {
        await tester.ensureVisible(action);
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(find.text('Preview panel'), findsOneWidget);
        await tester.tap(find.text('Close panel'));
        await tester.pumpAndSettle();
      }
      expect(launcher.requests.map((request) => request.module), [
        'status',
        if (canReadCost) 'cost',
      ]);
      for (final request in launcher.requests) {
        expect(request.product, 10);
        expect(request.scope, {80, 81});
        expect(request.readOnly, isTrue);
      }
      final basketLines = tester
          .widgetList<PurchaseBasketProductLine>(
            find.byType(PurchaseBasketProductLine),
          )
          .expand((group) => group.lines);
      expect(basketLines, unorderedEquals(restoredLines));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('product creation shortcut returns to the same draft', (
    tester,
  ) async {
    const locale = Locale('en');
    useTranslations(locale);
    setScreenSize(tester, const Size(1200, 900));
    final references = _LayoutReferences();
    final access = AccessCubit(
      getMyAccess: GetMyAccessUseCase(_LayoutAccess(catalogManage: true)),
    );
    await access.load();
    sl.registerSingleton<PurchaseInvoiceReferenceRepository>(references);
    sl.registerFactory(
      () => PurchaseInvoiceFormCubit(
        invoices: _Invoices(),
        references: references,
        stash: stash,
        readAccess: () => access.state.snapshot,
      ),
    );
    final router = GoRouter(
      initialLocation: PurchaseInvoicesRoutes.create.path,
      routes: [
        ...buildPurchaseInvoicesGoRoutes(),
        GoRoute(
          path: ProductsRoutes.newProduct.path,
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () => context.go(PurchaseInvoicesRoutes.create.path),
              child: Text('Catalog entry ${state.uri.queryParameters['quick']}'),
            ),
          ),
        ),
      ],
    );
    addTearDown(() async {
      router.dispose();
      await access.close();
      await sl.reset();
    });
    await tester.pumpWidget(
      BlocProvider.value(
        value: access,
        child: buildTestApp(
          router: router,
          locale: locale,
          direction: TextDirection.ltr,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final number = find.byWidgetPredicate(
      (widget) =>
          widget is AppTextField &&
          widget.labelKey == PurchasingInvoiceKeys.invoiceNumber,
    );
    await tester.ensureVisible(number);
    await tester.enterText(number, 'UNSAVED-71');
    final create = find.text(PurchaseEntryKeys.newProduct.en);
    await tester.ensureVisible(create);
    await tester.tap(create);
    await tester.pumpAndSettle();
    final returnToInvoice = find.text('Catalog entry 1');
    expect(returnToInvoice, findsOneWidget);
    await tester.tap(returnToInvoice);
    await tester.pumpAndSettle();
    expect(find.text('UNSAVED-71'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('catalog entry keeps the draft through read, validation and save failures', (tester) async {
    const locale = Locale('en');
    useTranslations(locale);
    setScreenSize(tester, const Size(1200, 900));
    final references = _RetryReferences();
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(_LayoutAccess()));
    await access.load();
    final cubit = PurchaseInvoiceFormCubit(
      invoices: _RejectedInvoices(),
      references: references,
      stash: stash,
      readAccess: () => access.state.snapshot,
    );
    sl.registerSingleton<PurchaseInvoiceReferenceRepository>(references);
    sl.registerSingleton<ScanService>(FakeScanService());
    sl.registerFactory<PurchaseInvoiceFormCubit>(() => cubit);
    final router = GoRouter(
      initialLocation: PurchaseInvoicesRoutes.create.path,
      routes: buildPurchaseInvoicesGoRoutes(),
    );
    addTearDown(() async {
      router.dispose();
      await access.close();
      await sl.reset();
    });
    await tester.pumpWidget(BlocProvider.value(
      value: access,
      child: buildTestApp(router: router, locale: locale, direction: TextDirection.ltr, textScale: 1.3),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cotton shirt'));
    await tester.pumpAndSettle();
    expect(find.text(const NetworkFailure().messageKey.en), findsOneWidget);
    await tester.tap(find.text(CommonKeys.retry.en));
    await tester.pumpAndSettle();
    expect(find.byType(PurchaseEntryDialog), findsOneWidget);
    expect(find.textContaining('USD'), findsWidgets);
    final entry = find.byType(PurchaseEntryDialog);
    Finder field(PurchasingInvoiceKeys key) => find.descendant(
      of: entry,
      matching: find.byWidgetPredicate((w) => w is AppTextField && w.labelKey == key),
    );
    final quantity = field(PurchasingInvoiceKeys.fillQuantity);
    final cost = field(PurchasingInvoiceKeys.fillCost);
    await tester.ensureVisible(quantity);
    await tester.enterText(quantity, '3');
    await tester.ensureVisible(cost);
    await tester.enterText(cost, '0');
    final apply = find.text(PurchaseEntryKeys.applyBoth.en);
    await tester.ensureVisible(apply);
    await tester.tap(apply);
    await tester.pumpAndSettle();
    expect(find.text(PurchasingInvoiceKeys.invalidCost.en), findsOneWidget);
    expect(tester.widget<AppTextField>(quantity).controller.text, '3');
    await tester.enterText(cost, '4.5');
    await tester.pumpAndSettle();
    await tester.ensureVisible(apply);
    await tester.tap(apply);
    await tester.pumpAndSettle();
    final undo = find.byTooltip(CommonKeys.undo.en);
    await tester.ensureVisible(undo);
    await tester.tap(undo);
    await tester.pumpAndSettle();
    final add = find.text(PurchaseEntryKeys.addToInvoice.en);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.byType(PurchaseEntryDialog), findsOneWidget);
    expect(find.text(PurchasingInvoiceKeys.invalidDraftLines.en), findsOneWidget);
    await tester.ensureVisible(apply);
    await tester.tap(apply);
    await tester.pumpAndSettle();
    await tester.tap(add);
    await tester.pumpAndSettle();
    final line = tester.widget<PurchaseBasketProductLine>(find.byType(PurchaseBasketProductLine)).lines.single;
    expect(line.quantity, Decimal.fromInt(3));
    expect(line.unitCost, Decimal.parse('4.5'));
    await cubit.selectSupplier(const PurchaseSupplierOption(
      id: 31, partyId: 20, name: 'Supplier', defaultCurrencyId: null, paymentTermsDays: 4,
    ));
    cubit.change((form) => form.copyWith(invoiceNumber: 'DRAFT-81'));
    await tester.pumpAndSettle();
    final ready = cubit.state as PurchaseInvoiceFormReady;
    expect(ready.canSave, isTrue);
    await tester.tap(find.text(PurchasingInvoiceKeys.saveDraft.en));
    await tester.pumpAndSettle();
    final failed = cubit.state as PurchaseInvoiceFormReady;
    expect(failed.messageKey, const NetworkFailure().messageKey);
    expect(failed.form, ready.form);
    expect(failed.dirty, isTrue);
    expect(find.byType(PurchaseBasketProductLine), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('a new invoice starts in the base currency at rate one', () async {
    final cubit = build(_access());
    await cubit.start(null);
    final ready = cubit.state as PurchaseInvoiceFormReady;
    expect(ready.form.currency?.id, 1);
    expect(ready.form.exchangeRate, '1');
    expect(ready.canSave, isFalse);
    await cubit.close();
  });

  test('the base currency keeps rate one without a manual switch', () async {
    final cubit = build(_access());
    await cubit.start(null);
    final ready = cubit.state as PurchaseInvoiceFormReady;
    expect(ready.isBaseCurrency, isTrue);
    expect(ready.manualRate, isFalse);
    expect(ready.form.exchangeRate, '1');
    await cubit.close();
  });

  test('entry is unavailable without the cost permission', () async {
    final cubit = build(_access(costs: false));
    await cubit.start(null);
    expect(cubit.state, isA<PurchaseInvoiceFormUnavailable>());
    await cubit.close();
  });

  test('foreign currency selection loads the branch-scoped FX quote', () async {
    final quote = ApprovedExchangeRate(
      fromCurrencyId: 2,
      toCurrencyId: 1,
      rate: Decimal.parse('0.00645'),
      source: 'manual',
      rateId: 12,
      rateDate: DateTime(2026, 12, 24),
      isStale: true,
    );
    final invoices = _Invoices(quote);
    final cubit = PurchaseInvoiceFormCubit(
      invoices: invoices,
      references: _References(),
      stash: stash,
      readAccess: () => _access(),
      today: () => DateTime(2026, 12, 24),
    );
    await cubit.start(null);
    await cubit.selectCurrency(
      PurchaseCurrencyOption(
        id: 2,
        code: 'SYP',
        name: 'Syrian pound',
        isBase: false,
        rounding: MoneyRounding(decimalPlaces: 0),
      ),
    );
    final ready = cubit.state as PurchaseInvoiceFormReady;
    expect(invoices.requestedBranchId, 1);
    expect(ready.fxQuote, quote);
    expect(ready.fxQuote?.isStale, isTrue);
    expect(ready.form.exchangeRate, '0.00645');
    await cubit.close();
  });

  test(
    'the purchase field uses the policy default, preserves a manual value on date change and restores approved sides',
    () async {
      final options = FxRateOptions.fromJson({
        'default_side': 'SELL',
        'rate_id': 12,
        'buy_quote': '142',
        'book_quote': '143',
        'sell_quote': '144',
        'min_quote': '141.12',
        'max_quote': '146.88',
        'max_deviation_percent': '2',
      });
      final quote = ApprovedExchangeRate(
        fromCurrencyId: 2,
        toCurrencyId: 1,
        rate: Decimal.parse('0.00694444'),
        source: 'manual',
        rateId: 12,
        options: options,
      );
      final currency = PurchaseCurrencyOption(
        id: 2,
        code: 'SYP',
        name: 'Syrian pound',
        isBase: false,
        rounding: MoneyRounding(decimalPlaces: 0),
      );
      final cubit = build(_access(manualFx: true), quote: quote);
      await cubit.start(null);
      await cubit.selectCurrency(currency);
      PurchaseInvoiceFormReady ready(PurchaseInvoiceFormCubit cubit) =>
          cubit.state as PurchaseInvoiceFormReady;
      expect(
        ready(cubit).form.rateSelection,
        options.approved(FxRateSide.sell),
      );
      cubit.selectRate(options.typed('146', FxRateSide.sell));
      await cubit.selectDate(DateTime(2026, 12, 1));
      expect(ready(cubit).manualRate, isTrue);
      expect(ready(cubit).form.rateSelection?.text, '146');
      expect(ready(cubit).form.exchangeRateReason, isEmpty);
      cubit.selectRate(options.approved(FxRateSide.book));
      expect(
        ready(cubit).form.rateSelection,
        options.approved(FxRateSide.book),
      );
      expect(ready(cubit).manualRate, isFalse);
      await cubit.close();

      final withoutManual = build(_access(), quote: quote);
      await withoutManual.start(null);
      await withoutManual.selectCurrency(currency);
      withoutManual.selectRate(options.typed('146', FxRateSide.sell));
      expect(
        ready(withoutManual).form.rateSelection,
        options.approved(FxRateSide.sell),
      );
      withoutManual.selectRate(options.approved(FxRateSide.buy));
      expect(
        ready(withoutManual).form.rateSelection,
        options.approved(FxRateSide.buy),
      );
      await withoutManual.close();
    },
  );

  test(
    'a missing approved rate supports manual input only with permission',
    () async {
      const missing = ValidationFailure(
        messageKey: ErpErrorKeys.transferRateInvalid,
      );
      final currency = PurchaseCurrencyOption(
        id: 2,
        code: 'SYP',
        name: 'Syrian pound',
        isBase: false,
        rounding: MoneyRounding(decimalPlaces: 0),
      );
      const manual = FxRateSelection(FxRateSide.manual, '144');
      for (final canManual in [false, true]) {
        final cubit = build(_access(manualFx: canManual), failure: missing);
        await cubit.start(null);
        await cubit.selectCurrency(currency);
        cubit.change((form) => form.copyWith(supplierId: 7));
        cubit.selectRate(manual);
        final current = cubit.state as PurchaseInvoiceFormReady;
        expect(current.missingApprovedRate, isTrue);
        expect(current.form.rateSelection, canManual ? manual : null);
        expect(current.form.exchangeRateReason, isEmpty);
        expect(current.form.exchangeRate, canManual ? isNotEmpty : isEmpty);
        await cubit.close();
      }

      final offline = build(
        _access(manualFx: true),
        failure: const NetworkFailure(),
      );
      await offline.start(null);
      await offline.selectCurrency(currency);
      offline.selectRate(manual);
      final current = offline.state as PurchaseInvoiceFormReady;
      expect(current.missingApprovedRate, isFalse);
      expect(current.form.rateSelection, isNull);
      await offline.close();
    },
  );

  test(
    'posted invoice seeds unpriced quantities and only saves through createDraft',
    () async {
      final old = _source(42);
      final today = DateTime(2026, 12, 24);
      final invoices = _Invoices(
        ApprovedExchangeRate(
          fromCurrencyId: 2,
          toCurrencyId: 1,
          rate: Decimal.parse('0.5'),
          source: 'manual',
          rateId: 12,
          rateDate: today,
          isStale: false,
        ),
      )..source = old;
      final cubit = PurchaseInvoiceFormCubit(
        invoices: invoices,
        references: _References(),
        stash: stash,
        readAccess: _access,
        today: () => today,
      );
      addTearDown(cubit.close);
      await cubit.start(null, copyFrom: '42');
      final snapshot = (cubit.state as PurchaseInvoiceFormReady).form;
      expect(snapshot.invoiceId, isNull);
      expect(snapshot.supplierId, isNull);
      expect(snapshot.invoiceNumber, isEmpty);
      expect(snapshot.notes, isEmpty);
      expect(snapshot.exchangeRateReason, isEmpty);
      expect(snapshot.discount, isEmpty);
      expect(snapshot.invoiceDate, today);
      expect(snapshot.exchangeRate, '1');
      expect(snapshot.dueDate, isNull);
      final entry = snapshot.lines.single;
      expect(entry.needsCost, isTrue);
      expect(entry.quantity, Decimal.fromInt(3));
      expect(entry.warehouseId, 2);
      expect(entry.id, isNull);
      expect(entry.taxRateId, isNull);
      expect(entry.notes, isNull);
      expect(snapshot.previewTotal, isNull);
      expect(invoices.created, isNull);

      await cubit.selectSupplier(
        const PurchaseSupplierOption(
          id: 31,
          partyId: 20,
          name: 'New supplier',
          defaultCurrencyId: null,
          paymentTermsDays: 4,
        ),
      );
      await cubit.selectCurrency(
        PurchaseCurrencyOption(
          id: 2,
          name: 'Foreign',
          code: 'EUR',
          isBase: false,
          rounding: MoneyRounding(decimalPlaces: 2),
        ),
      );
      final selected = (cubit.state as PurchaseInvoiceFormReady).form;
      expect(selected.dueDate, DateTime(2027, 1, 3));
      expect(selected.exchangeRate, '0.5');
      expect(invoices.requestedRateDate, today);
      expect(await cubit.save(), isNull);
      cubit.change(
        (form) => form
            .copyWith(invoiceNumber: 'NEW-311')
            .applyProduct(
              productId: 81,
              productName: 'Product',
              variantLabels: {80: '080'},
              entries: [
                PurchaseEntryLine(
                  variantId: 80,
                  warehouseId: 2,
                  quantity: Decimal.fromInt(3),
                  unitCost: Decimal.fromInt(12),
                ),
              ],
            ),
      );
      expect(await cubit.save(), 99);
      final saved = invoices.created!;
      expect(saved.supplierId, 31);
      expect(saved.invoiceNumber, 'NEW-311');
      expect(saved.lines.single.id, isNull);
      expect(saved.lines.single.unitCost.toPlainString(), '12');
      expect(invoices.source, same(old));
      expect(old.items.first.unitCost!.toPlainString(), '50');
    },
  );

  test('closing the copied draft performs no write', () async {
    final invoices = _Invoices()..source = _source(42);
    final cubit = PurchaseInvoiceFormCubit(
      invoices: invoices,
      references: _References(),
      stash: stash,
      readAccess: _access,
    );
    await cubit.start(null, copyFrom: '42');
    expect(cubit.state, isA<PurchaseInvoiceFormReady>());
    await cubit.close();
    expect(invoices.created, isNull);
    expect(invoices.source!.id, 42);
  });

  for (final changed in [false, true]) {
    test('saved draft catalog return checks the server revision ($changed)', () async {
      final invoices = _Invoices(null, const NetworkFailure())
        ..source = _source(42, editable: true);
      PurchaseInvoiceFormCubit create() => PurchaseInvoiceFormCubit(
        invoices: invoices,
        references: _References(),
        stash: stash,
        readAccess: _access,
      );
      final first = create();
      await first.start(42);
      first.change((form) => form.copyWith(notes: 'unsaved edit'));
      expect(first.stashForProductCreation(), isTrue);
      await first.close();

      if (changed) {
        invoices.source = _source(42, editable: true, notes: 'server edit');
      }
      final reopened = create();
      await reopened.start(42);
      final ready = reopened.state as PurchaseInvoiceFormReady;
      expect(ready.form.notes, 'unsaved edit');
      expect(ready.form.lines.single.warehouseId, 2);
      expect(ready.dirty, isTrue);
      expect(ready.blocked, changed);
      await reopened.close();
    });
  }

  test('a copied draft resumes only from its own invoice route', () async {
    final invoices = _Invoices()..source = _source(42);
    PurchaseInvoiceFormCubit create() => PurchaseInvoiceFormCubit(
      invoices: invoices,
      references: _References(),
      stash: stash,
      readAccess: _access,
    );
    final first = create();
    await first.start(null, copyFrom: '42');
    first.change((form) => form.copyWith(notes: 'retain copied draft'));
    expect(first.stashForProductCreation(), isTrue);
    await first.close();

    final unrelated = create();
    await unrelated.start(null);
    expect((unrelated.state as PurchaseInvoiceFormReady).form.notes, isEmpty);
    await unrelated.close();

    final reopened = create();
    await reopened.start(null, copyFrom: '42');
    final ready = reopened.state as PurchaseInvoiceFormReady;
    expect(ready.form.notes, 'retain copied draft');
    expect(ready.form.lines.single.variantId, 80);
    expect(ready.dirty, isTrue);
    await reopened.close();
  });

  test('a stashed new invoice is restored once', () async {
    final first = build(_access());
    await first.start(null);
    first.change((form) => form.copyWith(notes: 'kept'));
    expect(first.stashForProductCreation(), isTrue);
    await first.close();

    final second = build(_access());
    await second.start(null);
    expect((second.state as PurchaseInvoiceFormReady).form.notes, 'kept');
    await second.close();

    final third = build(_access());
    await third.start(null);
    expect((third.state as PurchaseInvoiceFormReady).form.notes, '');
    await third.close();
  });
}
