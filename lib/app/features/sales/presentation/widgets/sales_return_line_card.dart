import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_detail_fields.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/domain/sales_return.dart';
import 'package:accounting_software/app/features/sales/presentation/cubit/sales_return_cubit.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'sales_values.dart';

class SalesReturnLineCard extends StatefulWidget {
  const SalesReturnLineCard({
    super.key,
    required this.line,
    required this.cubit,
    required this.state,
  });
  final ReturnableLine line;
  final SalesReturnCubit cubit;
  final SalesReturnState state;

  @override
  State<SalesReturnLineCard> createState() => _SalesReturnLineCardState();
}

class _SalesReturnLineCardState extends State<SalesReturnLineCard> {
  final _reason = TextEditingController();

  @override
  void didUpdateWidget(covariant SalesReturnLineCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state.items[widget.line.id] == null) _reason.clear();
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final line = widget.line;
    final state = widget.state;
    final cubit = widget.cubit;
    final selected = state.items[line.id];
    final enabled = !state.locked && line.remaining > Decimal.zero;
    final quantity = selected?.quantity ?? Decimal.zero;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: context.ui.spacing.sm,
        children: [
          AppText.raw(line.product, type: AppTextType.titleMedium),
          AppText.raw([?line.sku, ?line.color, ?line.size].join(' · ')),
          AppDetailFields(
            fields: [
              AppDetailField(SalesKeys.sold, AppText.raw(line.sold.toString())),
              AppDetailField(
                SalesKeys.returned,
                AppText.raw(line.returned.toString()),
              ),
              AppDetailField(
                SalesKeys.remaining,
                AppText.raw(line.remaining.toString()),
              ),
              AppDetailField(
                SalesKeys.unitPrice,
                saleAmount(cubit.context.invoice, value: line.refundPrice),
              ),
            ],
          ),
          Wrap(
            spacing: context.ui.spacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppSwitch(
                value: selected != null,
                labelKey: SalesKeys.selectItem,
                onChanged: enabled
                    ? (value) => cubit.quantity(
                        line,
                        value ? Decimal.one : Decimal.zero,
                      )
                    : null,
              ),
              AppIconButton(
                AppIcons.remove,
                tooltipKey: SalesKeys.decrease,
                onPressed: enabled && quantity > Decimal.zero
                    ? () => cubit.quantity(line, quantity - Decimal.one)
                    : null,
              ),
              AppText.raw(quantity.toString(), type: AppTextType.docCode),
              AppIconButton(
                AppIcons.add,
                tooltipKey: SalesKeys.increase,
                onPressed: enabled && quantity < line.remaining
                    ? () => cubit.quantity(line, quantity + Decimal.one)
                    : null,
              ),
            ],
          ),
          if (selected != null) ...[
            const AppText(SalesKeys.condition),
            AppChipSelect<ReturnCondition>(
              enabled: enabled,
              multiple: false,
              selected: {selected.condition},
              options: [
                for (final condition in ReturnCondition.values)
                  AppChipOption(
                    value: condition,
                    label: conditionLabel(condition).tr(context: context),
                  ),
              ],
              onChanged: (values) =>
                  cubit.details(selected, condition: values.firstOrNull),
            ),
            AppTextField(
              controller: _reason,
              labelKey: SalesKeys.reason,
              enabled: enabled,
              isRequired: true,
              inputFormatters: [LengthLimitingTextInputFormatter(250)],
              onChanged: (value) => cubit.details(selected, reason: value),
            ),
            AppSwitch(
              value: selected.restock,
              labelKey: SalesKeys.restock,
              onChanged: enabled
                  ? (value) => cubit.details(selected, restock: value)
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}
