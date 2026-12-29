import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';

import '../../domain/purchase_return.dart';
import '../localization/return_keys.dart';
import '../return_editor_cubit.dart';
import 'return_document_product_line.dart';
import 'return_input.dart';
import 'return_values.dart';

class ReturnProductLines extends StatelessWidget {
  const ReturnProductLines(
    this.editor,
    this.invoice, {
    super.key,
    required this.editable,
  });
  final ReturnEditorCubit editor;
  final ReturnInvoice invoice;
  final bool editable;

  @override
  Widget build(BuildContext context) {
    final groups = <Object, List<ReturnInvoiceLine>>{};
    for (final line in invoice.lines) {
      if (editor.variant != null && line.variantId != editor.variant) continue;
      final key = line.productId > 0 ? line.productId : (line.id,);
      (groups[key] ??= []).add(line);
    }
    return AppPageSection(
      titleKey: ReturnKeys.lines,
      children: [
        if (groups.isEmpty) const AppText(ReturnKeys.noLines),
        AppButton(
          ReturnKeys.allAvailable,
          variant: AppButtonVariant.outlined,
          onPressed: editable && editor.balances != null
              ? editor.fillAvailable
              : null,
        ),
        for (final group in groups.entries)
          _product(context, group.key, group.value),
      ],
    ).build();
  }

  Widget _product(
    BuildContext context,
    Object key,
    List<ReturnInvoiceLine> lines,
  ) {
    final preview = ReturnPreview.calculate(
      invoice,
      editor.draft.parsed ?? const {},
      scopedLines: lines,
    );
    final prices = lines.map((line) => line.cost).toSet();
    final available = lines.fold(
      Decimal.zero,
      (sum, line) => sum + line.available,
    );
    return ReturnDocumentProductLine(
      key: ValueKey(key),
      name: lines.first.product ?? lines.first.variant,
      initiallyExpanded: lines.length == 1 || preview.pieces > Decimal.zero,
      fields: [
        (label: ReturnKeys.available, value: AppText.raw('$available')),
        if (prices.length == 1)
          (
            label: ReturnKeys.unitCost,
            value: returnAmount(
              Money(prices.single, invoice.currencyId),
              invoice.currencyCode,
            ),
          ),
        if (preview.pieces > Decimal.zero) ...[
          (label: ReturnKeys.quantity, value: AppText.raw('${preview.pieces}')),
          (
            label: ReturnKeys.total,
            value: returnAmount(preview.total, invoice.currencyCode),
          ),
        ],
      ],
      details: [
        for (final line in lines) ...[
          ValueOrDash(value: line.variant),
          Wrap(
            spacing: context.ui.spacing.md,
            runSpacing: context.ui.spacing.sm,
            children: [
              ReturnField(
                ReturnKeys.available,
                AppText.raw(line.available.toString()),
                key: ValueKey(('returnable', line.id)),
              ),
              ReturnField(
                ReturnKeys.unitCost,
                returnAmount(
                  Money(line.cost, invoice.currencyId),
                  invoice.currencyCode,
                ),
              ),
            ],
          ),
          ReturnInput(
            key: ValueKey(line.id),
            label: ReturnKeys.quantity,
            value: editor.draft.quantities[line.id] ?? '',
            enabled: editable && line.available > Decimal.zero,
            numeric: true,
            changed: (value) => editor.quantity(line.id, value),
          ),
        ],
      ],
    );
  }
}
