import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/sales/domain/sales_repository.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'package:accounting_software/app/features/sales/presentation/pages/sales_detail_page.dart';
import 'package:accounting_software/app/features/sales/presentation/sales_receipt.dart';

import '../../helpers/localized_app.dart';
import 'sales_fixtures.dart';

void main() {
  for (final (width, rtl) in [
    (360.0, true),
    (600.0, false),
    (900.0, true),
    (1200.0, false),
  ]) {
    testWidgets(
      'S80-AC2/AC3 invoice actions and copy snapshot at width $width, RTL $rtl',
      (tester) async {
        final locale = Locale(rtl ? 'ar' : 'en');
        useTranslations(locale);
        setScreenSize(tester, Size(width, 900));
        final repository = TestSalesRepository();
        sl.registerSingleton<SalesRepository>(repository);
        addTearDown(() => sl.unregister<SalesRepository>());
        await tester.pumpWidget(
          buildTestApp(
            locale: locale,
            direction: rtl ? TextDirection.rtl : TextDirection.ltr,
            home: const Scaffold(body: SalesDetailPage(id: 11)),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final returnButton = tester.widget<AppButton>(
          find.byWidgetPredicate(
            (widget) =>
                widget is AppButton && widget.labelKey == SalesKeys.newReturn,
          ),
        );
        expect(returnButton.onPressed, isNotNull);
        expect(
          find.text(rtl ? 'إلغاء الفاتورة' : 'Cancel invoice'),
          findsNothing,
        );
        final context = tester.element(find.byType(SalesDetailPage));
        String receiptText(bool copy) =>
            (SalesReceipt.compose(
                      context,
                      documentFixture,
                      copy: copy,
                    ).records.single.elements.single.value
                    as PrintTextValue)
                .value;
        final original = receiptText(false);
        final reprint = receiptText(true);
        final copy = rtl ? SalesKeys.copy.ar : SalesKeys.copy.en;
        expect(reprint, contains('\n$copy\n'));
        expect(reprint.replaceFirst('\n$copy\n', '\n'), original);
        expect(repository.submitted, isEmpty);
        expect(original, contains('INV-1234'));
        expect(original, contains('Original cashier'));
        expect(original, contains('معطف وقت البيع'));
        expect(original, contains('25.00'));
      },
    );
  }
}
