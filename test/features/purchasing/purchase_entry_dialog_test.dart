import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_entry_plan.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_form.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchase_entry_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/form/purchase_entry_dialog.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/form/purchase_entry_value_section.dart';
import 'package:dartz/dartz.dart';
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
          addTearDown(() => sl.unregister<ScanService>());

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
                    onPressed: () => showAppFormDialog<PurchaseInvoiceForm>(
                      context,
                      (_) => PurchaseEntryDialog(
                        form: form,
                        productId: 10,
                        productName: 'Shirt',
                        references: _References(),
                        warehouses: const [],
                        access: access,
                        canScan: () => true,
                      ),
                    ),
                    child: const Text('Open entry'),
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('Open entry'));
          await tester.pumpAndSettle();
          final section = find.byWidgetPredicate(
            (widget) =>
                widget is PurchaseEntryValueSection &&
                widget.field == PurchaseEntryField.quantity,
          );
          final variantLevel = find.descendant(
            of: section,
            matching: find.text(
              rtl
                  ? PurchaseEntryKeys.levelVariant.ar
                  : PurchaseEntryKeys.levelVariant.en,
            ),
          );
          await tester.ensureVisible(variantLevel);
          await tester.tap(variantLevel);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final fifth = find
              .descendant(of: section, matching: find.byType(EditableText))
              .at(4);
          await tester.ensureVisible(fifth);
          await tester.enterText(fifth, '7');
          await tester.pump();
          expect(tester.widget<EditableText>(fifth).controller.text, '7');
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
