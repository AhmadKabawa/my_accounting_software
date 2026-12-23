import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import '../localization/purchasing_invoice_keys.dart';
import 'purchase_variant_matrix.dart';

class PurchaseDraftQuickFill extends StatelessWidget {
  const PurchaseDraftQuickFill({
    super.key,
    required this.matrix,
    required this.quantity,
    required this.cost,
    required this.enabled,
    required this.onValidation,
  });

  final PurchaseVariantMatrix matrix;
  final TextEditingController quantity;
  final TextEditingController cost;
  final bool enabled;
  final ValueChanged<AppKey?> onValidation;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.sm,
    children: [
      FormFieldRow(
        children: [
          _field(
            quantity,
            PurchasingInvoiceKeys.fillQuantity,
            PurchasingInvoiceKeys.invalidQuantity,
            matrix.fillQuantity,
          ),
          _field(
            cost,
            PurchasingInvoiceKeys.fillCost,
            PurchasingInvoiceKeys.invalidCost,
            matrix.fillUnitCost,
          ),
        ],
      ),
      AppText.raw(
        PurchasingInvoiceKeys.matrixFillEffect.tr(
          context: context,
          namedArgs: {
            'count': '${matrix.controller.activeKeys.length}',
            'total': '${matrix.controller.activeKeys.length}',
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
    enabled: enabled,
    suffix: AppIconButton(
      AppIcons.check,
      tooltipKey: label,
      onPressed: !enabled
          ? null
          : () {
              final value = Decimal.tryParse(controller.text.trim());
              final result = value == null ? null : apply(value);
              onValidation(
                result == null ||
                        result.status == MatrixApplyStatus.invalidInput
                    ? validation
                    : null,
              );
            },
    ),
  );
}
