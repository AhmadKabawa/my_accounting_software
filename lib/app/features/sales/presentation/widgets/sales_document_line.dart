import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_detail_fields.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';

import 'sales_values.dart';

/// History currently identifies the saved line only. Names and SKU are
/// display values, so they cannot identify a common parent across lines.
class SalesDocumentLine extends StatefulWidget {
  const SalesDocumentLine({super.key, required this.row, required this.line});

  final SalesHistoryRow row;
  final SalesHistoryLine line;

  @override
  State<SalesDocumentLine> createState() => _SalesDocumentLineState();
}

class _SalesDocumentLineState extends State<SalesDocumentLine> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final line = widget.line;
    final row = widget.row;
    final identity = AppText.raw(line.product, type: AppTextType.titleMedium);
    final variant = [?line.sku, ?line.color, ?line.size].join(' · ');
    final adapter = sl.isRegistered<ProductLineDocumentAdapter>()
        ? sl<ProductLineDocumentAdapter>()
        : null;
    final fields = [
      (label: SalesKeys.quantity, value: saleNumber(line.quantity.toString())),
      (label: SalesKeys.unitPrice, value: saleAmount(row, value: line.price)),
      (label: SalesKeys.net, value: saleAmount(row, value: line.net)),
    ];
    final detail = [
      if (line.returned case final quantity?)
        AppDetailField(SalesKeys.returned, saleNumber(quantity.toString())),
      if (line.discount case final discount?)
        AppDetailField(SalesKeys.discount, saleAmount(row, value: discount)),
      if (line.condition case final condition?)
        AppDetailField(SalesKeys.condition, AppText(conditionLabel(condition))),
      if (line.reason case final reason?)
        AppDetailField(SalesKeys.reason, AppText.raw(reason)),
      if (line.restock case final restock?)
        AppDetailField(
          SalesKeys.restock,
          AppText(
            restock ? SalesKeys.returnedToStock : SalesKeys.noStockMovement,
          ),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        if (adapter == null) ...[
          identity,
          AppDetailFields(
            fields: [
              for (final field in fields)
                AppDetailField(field.label, field.value),
            ],
          ),
        ] else
          adapter.invoiceLine(
            identity: identity,
            fields: fields,
            expanded: _expanded,
            onToggle: detail.isEmpty && variant.isEmpty
                ? null
                : () => setState(() => _expanded = !_expanded),
          ),
        if (adapter == null || _expanded) ...[
          if (variant.isNotEmpty) AppText.raw(variant),
          if (detail.isNotEmpty) AppDetailFields(fields: detail),
        ],
      ],
    );
  }
}
