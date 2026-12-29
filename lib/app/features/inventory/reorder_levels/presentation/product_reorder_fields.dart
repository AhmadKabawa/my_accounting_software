import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import '../domain/product_reorder_policy.dart';
import 'product_reorder_keys.dart';
import 'reorder_keys.dart';

class ProductReorderFields extends StatelessWidget {
  const ProductReorderFields({
    super.key,
    required this.policy,
    required this.variant,
    required this.onVariant,
    required this.canEdit,
    required this.onEdit,
    required this.onRemove,
    this.defaultEditor,
    this.variantEditor,
  });

  final ProductReorderPolicy policy;
  final PolicyVariant? variant;
  final ValueChanged<int?>? onVariant;
  final bool canEdit;
  final ValueChanged<int?> onEdit;
  final ValueChanged<int?> onRemove;
  final Widget? defaultEditor;
  final Widget? variantEditor;

  @override
  Widget build(BuildContext context) {
    final selected = variant;
    return Column(
      spacing: context.ui.spacing.md,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!canEdit && defaultEditor == null && variantEditor == null)
          const InlineBanner(messageKey: ProductReorderKeys.viewOnly),
        const AppText(
          ProductReorderKeys.productDefault,
          type: AppTextType.titleSmall,
        ),
        _levels(policy.defaultLevels),
        if (policy.mixedUnits)
          const InlineBanner(messageKey: ProductReorderKeys.mixedUnits),
        if (defaultEditor case final editor?)
          editor
        else if (canEdit && variantEditor == null)
          _actions(
            context,
            onEdit: policy.mixedUnits ? null : () => onEdit(null),
            onRemove: policy.defaultLevels == null
                ? null
                : () => onRemove(null),
            removeLabel: ProductReorderKeys.removeDefault,
          ),
        if (defaultEditor == null && policy.variants.isEmpty)
          const AppText(ReorderKeys.empty)
        else if (defaultEditor == null)
          CoreEntityPickerField<int>(
            fieldWidth: AppFieldWidth.medium,
            label: ProductReorderKeys.variant.tr(context: context),
            selected: [if (selected != null) selected.id],
            options: [
              for (final row in policy.variants)
                AppEntityOption(
                  value: row.id,
                  label: row.label.isEmpty ? row.id.toString() : row.label,
                  subtitle: row.unit,
                ),
            ],
            readOnly: onVariant == null,
            onChanged: (ids) => onVariant?.call(ids.firstOrNull),
          ),
        if (selected != null && defaultEditor == null) ...[
          const AppText(
            ProductReorderKeys.effective,
            type: AppTextType.titleSmall,
          ),
          _levels(selected.levels, unit: selected.unit),
          AppText(switch (selected.source) {
            PolicySource.productDefault => ProductReorderKeys.productDefault,
            PolicySource.override => ProductReorderKeys.variantOverride,
            PolicySource.unitMismatch => ProductReorderKeys.unitMismatch,
            PolicySource.none => ProductReorderKeys.unset,
            PolicySource.unknown => ProductReorderKeys.unavailable,
          }),
          if (variantEditor case final editor?)
            editor
          else if (canEdit &&
              defaultEditor == null &&
              selected.source != PolicySource.unknown)
            _actions(
              context,
              onEdit: () => onEdit(selected.id),
              onRemove: selected.source == PolicySource.override
                  ? () => onRemove(selected.id)
                  : null,
              editLabel: ProductReorderKeys.editOverride,
              removeLabel: ProductReorderKeys.inherit,
            ),
        ],
      ],
    );
  }

  Widget _levels(PolicyLevels? levels, {String? unit}) => AppDetailFields(
    fields: [
      AppDetailField(ReorderKeys.minimum, _quantity(levels?.minimum, unit)),
      AppDetailField(ReorderKeys.reorder, _quantity(levels?.reorder, unit)),
    ],
  );

  Widget _quantity(Object? quantity, String? unit) => quantity == null
      ? const AppText(ProductReorderKeys.unset)
      : AppText.raw([quantity.toString(), ?unit].join(' '));

  Widget _actions(
    BuildContext context, {
    required VoidCallback? onEdit,
    required VoidCallback? onRemove,
    AppKey editLabel = ProductReorderKeys.editDefault,
    required AppKey removeLabel,
  }) => Wrap(
    spacing: context.ui.spacing.sm,
    runSpacing: context.ui.spacing.xs,
    children: [
      if (onEdit != null)
        AppButton(
          editLabel,
          variant: AppButtonVariant.outlined,
          onPressed: onEdit,
        ),
      if (onRemove != null)
        AppButton(
          removeLabel,
          variant: AppButtonVariant.text,
          onPressed: onRemove,
        ),
    ],
  );
}

class ProductReorderEditor extends StatelessWidget {
  const ProductReorderEditor({
    super.key,
    required this.minimum,
    required this.reorder,
    required this.enabled,
    required this.remove,
    required this.invalid,
    required this.onChanged,
    required this.onCancel,
    required this.applyToAll,
    this.removeLabel,
    this.onApplyToAll,
  });

  final TextEditingController minimum;
  final TextEditingController reorder;
  final bool enabled;
  final bool remove;
  final bool invalid;
  final VoidCallback onChanged;
  final VoidCallback onCancel;
  final bool applyToAll;
  final AppKey? removeLabel;
  final ValueChanged<bool>? onApplyToAll;

  @override
  Widget build(BuildContext context) => Column(
    spacing: context.ui.spacing.sm,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (remove)
        AppText(removeLabel!)
      else ...[
        FormFieldRow(
          children: [
            AppTextField(
              controller: minimum,
              labelKey: ReorderKeys.minimum,
              enabled: enabled,
              fieldWidth: AppFieldWidth.medium,
              isRequired: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => onChanged(),
            ),
            AppTextField(
              controller: reorder,
              labelKey: ReorderKeys.reorder,
              enabled: enabled,
              fieldWidth: AppFieldWidth.medium,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => onChanged(),
            ),
          ],
        ),
        if (invalid)
          const InlineBanner(
            messageKey: ReorderKeys.invalid,
            variant: InlineBannerVariant.error,
          ),
      ],
      if (onApplyToAll != null || applyToAll)
        AppSwitch(
          labelKey: ProductReorderKeys.applyAll,
          value: applyToAll,
          onChanged: onApplyToAll,
        ),
      if (enabled)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            ReorderKeys.discard,
            variant: AppButtonVariant.text,
            onPressed: onCancel,
          ),
        ),
    ],
  );
}
