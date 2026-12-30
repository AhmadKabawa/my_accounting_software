import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import '../localization/purchasing_invoice_keys.dart';
import 'purchase_variant_matrix.dart';

class PurchaseDraftQuickFill extends StatefulWidget {
  const PurchaseDraftQuickFill({
    super.key,
    required this.matrix,
    required this.quantity,
    required this.cost,
    required this.enabled,
    required this.onValidation,
    this.showColorScope = true,
  });

  final PurchaseVariantMatrix matrix;
  final TextEditingController quantity;
  final TextEditingController cost;
  final bool enabled;
  final ValueChanged<AppKey?> onValidation;
  final bool showColorScope;

  @override
  State<PurchaseDraftQuickFill> createState() => _PurchaseDraftQuickFillState();
}

class _PurchaseDraftQuickFillState extends State<PurchaseDraftQuickFill> {
  int? _colorId;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.sm,
    children: [
      if (widget.showColorScope &&
          widget.matrix.costColorGroups.isNotEmpty) ...[
        CoreEntityPickerField<int>.fromSource(
          label: PurchasingInvoiceKeys.fillCostColor.tr(context: context),
          selected: [?_colorId],
          source: EntityPickerSource(
            canRead: widget.enabled,
            options: [
              for (final group in widget.matrix.costColorGroups.entries)
                AppEntityOption(value: group.key, label: group.value),
            ],
          ),
          onChanged: (ids) => setState(() {
            _colorId = ids.firstOrNull;
          }),
        ),
        if (_colorId == null)
          const AppText(
            PurchasingInvoiceKeys.fillCostEveryColor,
            type: AppTextType.bodySmall,
          ),
      ],
      FormFieldRow(
        children: [
          _field(
            widget.quantity,
            PurchasingInvoiceKeys.fillQuantity,
            PurchasingInvoiceKeys.invalidQuantity,
            widget.matrix.fillQuantity,
          ),
          _field(
            widget.cost,
            PurchasingInvoiceKeys.fillCost,
            PurchasingInvoiceKeys.invalidCost,
            (value) => widget.matrix.fillUnitCost(
              value,
              colorId: widget.showColorScope ? _colorId : null,
            ),
          ),
        ],
      ),
      AppText.raw(
        PurchasingInvoiceKeys.matrixCostFillEffect.tr(
          context: context,
          namedArgs: {
            'count':
                '${widget.matrix.costTargetCount(widget.showColorScope ? _colorId : null)}',
            'total': '${widget.matrix.controller.activeKeys.length}',
          },
        ),
      ),
    ],
  );

  Widget _field(
    TextEditingController controller,
    AppKey label,
    AppKey validation,
    MatrixApplyResult Function(Decimal) apply,
  ) => AppTextField(
    controller: controller,
    labelKey: label,
    fieldWidth: AppFieldWidth.medium,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    enabled: widget.enabled,
    suffix: AppIconButton(
      AppIcons.check,
      tooltipKey: label,
      onPressed: !widget.enabled
          ? null
          : () {
              final value = Decimal.tryParse(controller.text.trim());
              final result = value == null ? null : apply(value);
              widget.onValidation(
                result == null ||
                        result.status == MatrixApplyStatus.invalidInput
                    ? validation
                    : null,
              );
            },
    ),
  );
}
