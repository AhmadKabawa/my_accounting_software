import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/routing/purchase_invoices_routes.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoices_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_editor_cubit.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_editor_state.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/purchase_invoice_document_actions.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/purchase_return_repository.dart';
import 'package:accounting_software/app/features/purchasing/returns/presentation/routing/returns_routes.dart';
import 'returns/return_fixture.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_document_adapter_impl.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/return_access.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/purchase_return.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/purchase_invoice_values.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/purchase_invoice_read_view.dart';

import '../../helpers/localized_app.dart';

class _InvoiceRepository extends Fake implements PurchaseInvoicesRepository {}

class _InvoiceReturns extends ReturnRepositoryFake {
  int? requestedInvoice;

  @override
  Future<List<PurchaseReturn>> forInvoice(
    int invoice,
    ReturnAccess access,
  ) async {
    requestedInvoice = invoice;
    return [];
  }
}

void main() {
  final invoice = PurchaseInvoice(
    id: 9,
    supplierId: 1,
    branchId: 1,
    currencyId: 1,
    baseCurrencyId: 2,
    invoiceNumber: 'SUP-55',
    supplierName: 'Supplier A',
    exchangeRate: Decimal.parse('2'),
    invoiceDate: DateTime(2026, 12, 19),
    subtotal: Money.parse('10', 1),
    discount: Money.zero(1),
    tax: Money.zero(1),
    total: Money.parse('10', 1),
    totalBase: Money.parse('20', 2),
    status: PurchaseInvoiceStatus.posted,
    paymentStatus: PurchaseInvoicePaymentStatus.unpaid,
    currency: PurchaseCurrencyOption(
      id: 1,
      code: 'USD',
      name: 'US Dollar',
      isBase: false,
      rounding: MoneyRounding(decimalPlaces: 2),
    ),
    baseCurrency: PurchaseCurrencyOption(
      id: 2,
      code: 'SYP',
      name: 'Syrian Pound',
      isBase: true,
      rounding: MoneyRounding(decimalPlaces: 0),
    ),
    items: [
      PurchaseInvoiceItem(
        id: 4,
        productId: 2,
        productName: 'Model',
        variantId: 3,
        warehouseId: 2,
        quantity: Decimal.one,
        unitCost: Money.parse('10', 1),
        discount: Money.zero(1),
        tax: Money.zero(1),
        totalCost: Money.parse('10', 1),
        sku: 'SKU-1',
      ),
    ],
  );

  const access = AccessSnapshot(
    userId: 'buyer',
    username: 'buyer',
    email: null,
    isSuperAdmin: false,
    roles: [],
    permissions: {Permission('purchasing.view')},
    branches: [
      AccessBranch(
        id: 1,
        code: 'BR',
        name: 'Branch',
        canView: true,
        canOperate: false,
      ),
    ],
    warehouses: [],
    posTerminals: [],
  );

  testWidgets(
    'posted invoice opens a return independently of payment permission',
    (tester) async {
      useTranslations(const Locale('en'));
      final snapshot = returnSnapshot(
        permissions: const {
          Permission('purchasing.view'),
          Permission('purchasing.return'),
          Permission('costs.view'),
        },
      );
      final editor = PurchaseInvoiceEditorCubit(
        repository: _InvoiceRepository(),
        readAccess: () => snapshot,
      );
      addTearDown(editor.close);
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: PurchaseInvoiceDocumentActions(
              state: PurchaseInvoiceEditorReady(
                branchId: 1,
                canEdit: false,
                canPost: false,
                invoice: invoice,
              ),
              editor: editor,
              access: snapshot,
              canSeeCosts: true,
            ),
          ),
        ),
      );
      expect(find.text(ReturnKeys.invoiceAction.en), findsOneWidget);
      expect(find.text(PurchasingInvoiceKeys.paymentVoucher.en), findsNothing);
    },
  );

  testWidgets(
    'posted Copy opens create while Return keeps its independent guard',
    (tester) async {
      useTranslations(const Locale('en'));
      final access = returnSnapshot(
        permissions: const {
          Permission('purchasing.view'),
          Permission('purchasing.return'),
          Permission('purchasing.create'),
          Permission('costs.view'),
        },
      );
      final editor = PurchaseInvoiceEditorCubit(
        repository: _InvoiceRepository(),
        readAccess: () => access,
      );
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: PurchaseInvoiceDocumentActions(
                state: PurchaseInvoiceEditorReady(
                  branchId: 1,
                  canEdit: false,
                  canPost: false,
                  invoice: invoice,
                ),
                editor: editor,
                access: access,
                canSeeCosts: true,
              ),
            ),
          ),
          GoRoute(
            path: PurchaseInvoicesRoutes.create.path,
            builder: (_, state) => Scaffold(
              body: Text(
                'Copy source ${state.uri.queryParameters['copyFrom']}',
              ),
            ),
          ),
        ],
      );
      addTearDown(() async {
        router.dispose();
        await editor.close();
      });
      await tester.pumpWidget(
        buildTestApp(router: router, locale: const Locale('en')),
      );
      await tester.pumpAndSettle();
      expect(find.text(ReturnKeys.invoiceAction.en), findsOneWidget);
      expect(find.text(PurchasingInvoiceKeys.paymentVoucher.en), findsNothing);
      await tester.tap(find.text(PurchasingInvoiceKeys.createFromInvoice.en));
      await tester.pumpAndSettle();
      expect(find.text('Copy source 9'), findsOneWidget);
    },
  );

  for (final permitted in [true, false]) {
    testWidgets(
      'supplier detail link follows role read permission ($permitted)',
      (tester) async {
        useTranslations(const Locale('en'));
        final snapshot = returnSnapshot(
          permissions: {
            const Permission('purchasing.view'),
            if (permitted) const Permission('parties.view'),
          },
        );
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: AppPageBody(
                  child: PurchaseInvoiceReadView(
                    invoice: invoice,
                    access: snapshot,
                  ),
                ),
              ),
            ),
            GoRoute(
              path: PartiesRoutes.supplierDetails.path,
              name: PartiesRoutes.supplierDetails.name,
              builder: (_, state) => Scaffold(
                body: Text('Supplier role ${state.pathParameters['id']}'),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          buildTestApp(router: router, locale: const Locale('en')),
        );
        await tester.pumpAndSettle();
        final supplier = find.text('Supplier A');
        final link = find.ancestor(
          of: supplier,
          matching: find.byType(AppButton),
        );
        expect(supplier, findsOneWidget);
        if (permitted) {
          await tester.tap(link);
          await tester.pumpAndSettle();
          expect(find.text('Supplier role 1'), findsOneWidget);
        } else {
          expect(link, findsNothing);
        }
      },
    );
  }

  testWidgets('posted invoice loads the returns section for its own invoice', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    final returns = _InvoiceReturns();
    sl.registerSingleton<PurchaseReturnRepository>(returns);
    addTearDown(() => sl.reset());
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: AppPageBody(
            child: PurchaseInvoiceReadView(invoice: invoice, access: access),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(returns.requestedInvoice, invoice.id);
    expect(find.text(ReturnKeys.title.en), findsOneWidget);
    expect(find.text(ReturnKeys.empty.en), findsOneWidget);
  });

  testWidgets(
    'posted total displays its stored equivalent in the selected mode',
    (tester) async {
      useTranslations(const Locale('en'));
      Future<void> pump(AppMoneyDisplayMode mode) => tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: AppPageBody(
              child: PurchaseInvoiceReadView(
                invoice: invoice,
                access: access,
                displayMode: mode,
              ),
            ),
          ),
        ),
      );

      expect(find.text(PurchasingInvoiceKeys.retryPayment.en), findsNothing);
      final equivalent = find.textContaining(RegExp(r'≈.*20.*SYP'));
      await pump(AppMoneyDisplayMode.primaryOnly);
      expect(equivalent, findsNothing);
      await pump(AppMoneyDisplayMode.primaryWithTooltip);
      final total = find.byWidgetPredicate(
        (widget) => widget is AppMoneyText && widget.secondary != null,
      );
      expect(
        tester.widget<AppMoneyText>(total).secondary!.money,
        invoice.totalBase,
      );
      await tester.ensureVisible(total);
      await tester.tap(total);
      await tester.pumpAndSettle();
      expect(equivalent, findsOneWidget);
      await pump(AppMoneyDisplayMode.both);
      await tester.pumpAndSettle();
      expect(equivalent, findsOneWidget);
    },
  );

  testWidgets(
    'list keeps posted currency and reads the historical equivalent without an FX request',
    (tester) async {
      useTranslations(const Locale('en'));
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: AppMoneyDisplayPreferences(
              preferences: (
                branchId: 1,
                primary: 2,
                secondary: 1,
                mode: AppMoneyDisplayMode.both,
              ),
              load: (_, _, _, _) async =>
                  throw StateError('Posted rows must not fetch a rate'),
              child: PurchaseListTotalText(invoice),
            ),
          ),
        ),
      );
      final money = tester.widgetList<AppMoneyText>(find.byType(AppMoneyText));
      expect(money.first.money, invoice.total);
      expect(money.first.secondary!.money, invoice.totalBase);
      expect(find.textContaining(RegExp(r'≈.*20.*SYP')), findsOneWidget);
    },
  );

  testWidgets('group expansion does not nest invoice cards', (tester) async {
    useTranslations(const Locale('en'));
    sl.registerSingleton<ProductLineDocumentAdapter>(
      const ProductLineDocumentAdapterImpl(),
    );
    addTearDown(() async => sl.reset());
    setScreenSize(tester, const Size(360, 900));
    await tester.pumpWidget(
      buildTestApp(
        locale: const Locale('en'),
        home: Scaffold(
          body: AppPageBody(
            child: PurchaseInvoiceReadView(invoice: invoice, access: access),
          ),
        ),
      ),
    );
    expect(find.text('SKU-1'), findsNothing);
    final expand = find.byTooltip('Show variants');
    await tester.ensureVisible(expand);
    await tester.tap(expand);
    await tester.pumpAndSettle();
    expect(find.text('SKU-1'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(AppCard), matching: find.byType(AppCard)),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final rtl in [false, true]) {
      for (final dark in [false, true]) {
        testWidgets('read invoice $width rtl=$rtl dark=$dark', (tester) async {
          final locale = rtl ? const Locale('ar') : const Locale('en');
          useTranslations(locale);
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = Size(width, 900);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            buildTestApp(
              locale: locale,
              direction: rtl ? TextDirection.rtl : TextDirection.ltr,
              theme: dark ? AppTheme.dark() : AppTheme.light(),
              home: Scaffold(
                body: AppPageBody(
                  child: PurchaseInvoiceReadView(
                    invoice: invoice,
                    access: access,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('SUP-55'), findsOneWidget);
          expect(find.text('SKU-1'), findsOneWidget);
          expect(find.textContaining('20'), findsWidgets);
          final readOnly = PurchasingInvoiceKeys.readOnly;
          expect(find.text(rtl ? readOnly.ar : readOnly.en), findsOneWidget);
          expect(
            find.text(
              rtl
                  ? PurchasingInvoiceKeys.post.ar
                  : PurchasingInvoiceKeys.post.en,
            ),
            findsNothing,
          );
        });
      }
    }
  }
}
