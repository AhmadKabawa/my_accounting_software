import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_cell.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_document_adapter_impl.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_form.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchase_entry_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/matrix/purchase_variant_matrix.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/form/purchase_entry_dialog.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart' as mocks;

import '../../core/platform/scan/fake_scan_service.dart';
import '../../helpers/localized_app.dart';

class _Access extends mocks.Mock implements AccessCubit {}

class _References extends Fake implements PurchaseInvoiceReferenceRepository {
  @override
  Future<Either<Failure, PaginatedResult<PurchaseVariantOption>>> variants({
    required String search,
    required int page,
    int? productId,
  }) async => Right(
    PaginatedResult(
      items: [
        for (var id = 1; id <= 5; id++)
          PurchaseVariantOption(
            id: id,
            productId: 10,
            sku: 'S$id',
            colorId: 1,
            colorName: 'Blue',
            sizeId: id,
            sizeName: 'Size $id',
          ),
      ],
      totalCount: 5,
      currentPage: 1,
      totalPages: 1,
    ),
  );
}

void main() {
  testWidgets(
    'a size fill only affects its SKU and the warehouse override survives a cancelled discard',
    (tester) async {
      const locale = Locale('en');
      useTranslations(locale);
      setScreenSize(tester, const Size(1200, 960));
      final access = _Access();
      mocks.when(() => access.stream).thenAnswer((_) => const Stream.empty());
      sl.registerSingleton<ScanService>(FakeScanService());
      sl.registerSingleton<ProductLineDocumentAdapter>(
        const ProductLineDocumentAdapterImpl(),
      );
      addTearDown(() async {
        await sl.unregister<ScanService>();
        await sl.unregister<ProductLineDocumentAdapter>();
      });
      PurchaseInvoiceForm? submitted;
      final form = PurchaseInvoiceForm(
        branchId: 1,
        invoiceDate: DateTime(2026),
        warehouseId: 2,
        currency: PurchaseCurrencyOption(
          id: 1,
          code: 'USD',
          name: 'Dollar',
          isBase: true,
          rounding: MoneyRounding(decimalPlaces: 2),
        ),
      );
      await tester.pumpWidget(
        buildTestApp(
          locale: locale,
          direction: TextDirection.ltr,
          textScale: 1.25,
          theme: AppTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  submitted = await showTransactionDialog<PurchaseInvoiceForm>(
                    context,
                    (_) => PurchaseEntryDialog(
                      form: form,
                      productId: 10,
                      productName: 'Shirt',
                      references: _References(),
                      warehouses: const [
                        AccessWarehouse(
                          id: 2,
                          code: 'W',
                          name: 'Warehouse',
                          type: 'main',
                          branchId: 1,
                          isSellable: true,
                        ),
                        AccessWarehouse(
                          id: 3,
                          code: 'S',
                          name: 'Secondary',
                          type: 'main',
                          branchId: 1,
                          isSellable: true,
                        ),
                      ],
                      access: access,
                      canScan: () => true,
                    ),
                  );
                },
                child: const Text('Open entry'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open entry'));
      await tester.pumpAndSettle();
      expect(find.byType(AppMatrixEditor), findsNothing);

      Future<void> tapVisible(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      Finder picker(String key) => find.descendant(
        of: find.byKey(ValueKey(key)), matching: find.byType(InkWell),
      ).first;
      await tapVisible(picker('purchase.fill.scope'));
      await tapVisible(
        find.text(PurchaseEntryKeys.bySize.en.replaceFirst('{name}', 'Size 1')),
      );
      expect(
        find.text(
          PurchasingInvoiceKeys.matrixFillEffect.en
              .replaceFirst('{count}', '1')
              .replaceFirst('{total}', '5'),
        ),
        findsOneWidget,
      );
      Finder field(PurchasingInvoiceKeys key) =>
          find.byWidgetPredicate((w) => w is AppTextField && w.labelKey == key);
      await tester.enterText(field(PurchasingInvoiceKeys.fillQuantity), '2');
      await tester.enterText(field(PurchasingInvoiceKeys.fillCost), '6.75');
      await tapVisible(find.text(PurchaseEntryKeys.applyBoth.en));
      await tapVisible(find.text(PurchaseEntryKeys.variantDetails.en));
      await tapVisible(picker('purchase.receiving.1'));
      await tapVisible(find.text('Secondary'));
      await tapVisible(find.text(CommonKeys.cancel.en));
      await tapVisible(find.text(TemplateKeys.continueEditing.en));
      expect(submitted, isNull);
      await tapVisible(find.text(PurchaseEntryKeys.addToInvoice.en));
      final line = submitted!.lines.single;
      expect(line.variantId, 1);
      expect(line.warehouseId, 3);
      expect(line.quantity, Decimal.fromInt(2));
      expect(line.unitCost, Decimal.parse('6.75'));
      expect(tester.takeException(), isNull);
    },
  );

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final rtl in [false, true]) {
      for (final dark in [false, true]) {
        testWidgets('purchase entry edits the fifth variant at '
            '$width rtl=$rtl dark=$dark', (tester) async {
          final locale = Locale(rtl ? 'ar' : 'en');
          useTranslations(locale);
          setScreenSize(tester, Size(width, 900));
          final access = _Access();
          mocks
              .when(() => access.stream)
              .thenAnswer((_) => const Stream.empty());
          sl.registerSingleton<ScanService>(FakeScanService());
          sl.registerSingleton<ProductLineDocumentAdapter>(
            const ProductLineDocumentAdapterImpl(),
          );
          addTearDown(() async {
            await sl.unregister<ScanService>();
            await sl.unregister<ProductLineDocumentAdapter>();
          });
          PurchaseInvoiceForm? submitted;
          final form = PurchaseInvoiceForm(
            branchId: 1,
            invoiceDate: DateTime(2026),
            warehouseId: 2,
            currency: PurchaseCurrencyOption(
              id: 1,
              code: 'USD',
              name: 'Dollar',
              isBase: true,
              rounding: MoneyRounding(decimalPlaces: 2),
            ),
          );
          await tester.pumpWidget(
            buildTestApp(
              locale: locale,
              direction: rtl ? TextDirection.rtl : TextDirection.ltr,
              theme: dark ? AppTheme.dark() : AppTheme.light(),
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () async {
                      submitted = await showAppFormDialog<PurchaseInvoiceForm>(
                        context,
                        (_) => PurchaseEntryDialog(
                          form: form,
                          productId: 10,
                          productName: 'Shirt',
                          references: _References(),
                          warehouses: const [
                            AccessWarehouse(
                              id: 2,
                              code: 'W',
                              name: 'Warehouse',
                              type: 'main',
                              branchId: 1,
                              isSellable: true,
                            ),
                          ],
                          access: access,
                          canScan: () => true,
                        ),
                      );
                    },
                    child: const Text('Open entry'),
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('Open entry'));
          await tester.pumpAndSettle();
          expect(find.byType(AppMatrixEditor), findsNothing);
          final costField = find.byWidgetPredicate(
            (widget) =>
                widget is AppTextField &&
                widget.labelKey == PurchasingInvoiceKeys.fillCost,
          );
          await tester.ensureVisible(costField);
          await tester.enterText(costField, '10.5');
          final applyCost = find.byTooltip(
            rtl
                ? PurchasingInvoiceKeys.fillCost.ar
                : PurchasingInvoiceKeys.fillCost.en,
          );
          await tester.tap(applyCost);
          await tester.pumpAndSettle();

          final details = find.text(
            rtl
                ? PurchaseEntryKeys.variantDetails.ar
                : PurchaseEntryKeys.variantDetails.en,
          );
          await tester.ensureVisible(details);
          await tester.tap(details);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final cell = find.byWidgetPredicate(
            (widget) =>
                widget is MatrixCell &&
                widget.layer.id == PurchaseVariantMatrix.quantityLayer &&
                widget.cellKey == const MatrixCellKey('1', '5'),
          );
          final fifth = find.descendant(
            of: cell,
            matching: find.byType(EditableText),
          );
          await tester.ensureVisible(fifth);
          await tester.enterText(fifth, '7');
          await tester.testTextInput.receiveAction(TextInputAction.done);
          await tester.pumpAndSettle();

          final add = find.text(
            rtl
                ? PurchaseEntryKeys.addToInvoice.ar
                : PurchaseEntryKeys.addToInvoice.en,
          );
          await tester.tap(add);
          await tester.pumpAndSettle();
          expect(submitted?.lines.single.variantId, 5);
          expect(submitted?.lines.single.quantity, Decimal.fromInt(7));
          expect(submitted?.lines.single.unitCost, Decimal.parse('10.5'));
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
