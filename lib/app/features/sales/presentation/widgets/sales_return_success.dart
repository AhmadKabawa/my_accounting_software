import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/domain/sales_return.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_routes.dart';
import 'sales_values.dart';

class SalesReturnSuccess extends StatelessWidget {
  const SalesReturnSuccess({
    super.key,
    required this.invoice,
    required this.posted,
    required this.onBack,
  });

  final SalesHistoryRow invoice;
  final PostedSalesReturn posted;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => AppPageBody(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: context.ui.spacing.md,
      children: [
        const AppPageHeader(titleKey: SalesKeys.posted),
        AppText.raw(posted.number, type: AppTextType.docCode),
        saleAmount(invoice, value: posted.amount, prominent: true),
        if (posted.customer case final customer?
            when invoice.customerId == null)
          AppText.raw(customer),
        AppButtonGroup(
          buttons: [
            AppButton(
              SalesKeys.printReceipt,
              onPressed: () => SalesRoutes.push(
                context,
                '${SalesRoutes.postedReturn(posted.id)}?print=1&original=1',
              ),
            ),
            AppButton(SalesKeys.backToInvoice, onPressed: onBack),
          ],
        ),
      ],
    ),
  );
}
