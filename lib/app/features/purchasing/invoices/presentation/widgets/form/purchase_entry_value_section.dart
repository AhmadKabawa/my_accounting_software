import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import '../../../domain/purchase_entry_plan.dart';
import '../../../domain/purchase_invoice_reference_data.dart';
import '../../localization/purchase_entry_keys.dart';
import '../../localization/purchasing_invoice_keys.dart';

/// One value (quantity, cost or warehouse): the level it is set at, then one
/// input per group of that level.
class PurchaseEntryValueSection extends StatefulWidget {
  const PurchaseEntryValueSection({
    super.key,
    required this.plan,
    required this.field,
    required this.warehouses,
    required this.onChanged,
    required this.currencyCode,
  });

  final PurchaseEntryPlan plan;
  final PurchaseEntryField field;
  final List<AccessWarehouse> warehouses;
  final VoidCallback onChanged;
  final String currencyCode;

  @override
  State<PurchaseEntryValueSection> createState() =>
      _PurchaseEntryValueSectionState();
}

class _PurchaseEntryValueSectionState extends State<PurchaseEntryValueSection> {
  final _controllers = <String, TextEditingController>{};

  @override
  void didUpdateWidget(covariant PurchaseEntryValueSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    for (final entry in _controllers.entries) {
      final text = widget.plan.value(widget.field, entry.key);
      if (entry.value.text != text) entry.value.text = text;
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _set(String key, String value) {
    widget.plan.setValue(widget.field, key, value);
    widget.onChanged();
  }

  String _groupLabel(PurchaseVariantOption variant) {
    final none = variant.name ?? variant.sku;
    return switch (widget.plan.levels[widget.field]!) {
      PurchaseEntryLevel.product => PurchaseEntryKeys.allVariants.tr(
        context: context,
      ),
      PurchaseEntryLevel.color => variant.colorName ?? none,
      PurchaseEntryLevel.size => variant.sizeName ?? none,
      PurchaseEntryLevel.variant => [
        ?variant.colorName,
        ?variant.sizeName,
        if (variant.colorName == null && variant.sizeName == null) none,
      ].join(' / '),
    };
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final levels = plan.availableLevels;
    final groups = plan.groups(widget.field);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        AppText(switch (widget.field) {
          PurchaseEntryField.quantity => PurchaseEntryKeys.quantityBy,
          PurchaseEntryField.cost => PurchaseEntryKeys.costBy,
          PurchaseEntryField.warehouse => PurchaseEntryKeys.warehouseBy,
        }, type: AppTextType.titleSmall),
        if (widget.field == PurchaseEntryField.cost)
          AppText.raw(widget.currencyCode, type: AppTextType.bodySmall),
        if (levels.length > 1)
          AppChipSelect<PurchaseEntryLevel>(
            multiple: false,
            options: [
              for (final level in levels)
                AppChipOption(
                  value: level,
                  label: switch (level) {
                    PurchaseEntryLevel.product =>
                      PurchaseEntryKeys.levelProduct,
                    PurchaseEntryLevel.color => PurchaseEntryKeys.levelColor,
                    PurchaseEntryLevel.size => PurchaseEntryKeys.levelSize,
                    PurchaseEntryLevel.variant =>
                      PurchaseEntryKeys.levelVariant,
                  }.tr(context: context),
                ),
            ],
            selected: {plan.levels[widget.field]!},
            onChanged: (selected) {
              if (selected.isEmpty) return;
              plan.setLevel(widget.field, selected.first);
              for (final entry in _controllers.entries) {
                entry.value.text = plan.value(widget.field, entry.key);
              }
              widget.onChanged();
            },
          ),
        FormFieldRow(
          children: [
            for (final group in groups.entries)
              widget.field == PurchaseEntryField.warehouse
                  ? _warehouse(group.key, _groupLabel(group.value))
                  : _number(group.key, _groupLabel(group.value)),
          ],
        ),
      ],
    );
  }

  Widget _warehouse(String key, String label) => CoreEntityPickerField<int>(
    key: ValueKey(key),
    label: label,
    selected: [?int.tryParse(widget.plan.value(widget.field, key))],
    options: [
      for (final warehouse in widget.warehouses)
        AppEntityOption(value: warehouse.id, label: warehouse.name),
    ],
    onChanged: (ids) => _set(key, '${ids.firstOrNull ?? ''}'),
  );

  Widget _number(String key, String label) {
    final controller = _controllers.putIfAbsent(
      key,
      () => TextEditingController(text: widget.plan.value(widget.field, key)),
    );
    return Column(
      key: ValueKey(key),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppText.raw(label, type: AppTextType.bodySmall),
        if (widget.field == PurchaseEntryField.cost)
          AppMoneyInput.amount(
            controller: controller,
            amountLabel: PurchasingInvoiceKeys.unitCost,
            onAmountChanged: (value) => _set(key, value),
          )
        else
          AppTextField(
            controller: controller,
            labelKey: PurchasingInvoiceKeys.quantity,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (value) => _set(key, value),
          ),
      ],
    );
  }
}
