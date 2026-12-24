import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_inheritance.dart';
import '../localization/variants_keys.dart';
import '../logic/variant_matrix_inheritance.dart';

class VariantMatrixInheritanceFields extends StatelessWidget {
  const VariantMatrixInheritanceFields({
    super.key,
    required this.plan,
    required this.enabled,
    required this.selected,
    required this.onToggle,
    required this.onSelect,
  });

  final MatrixInheritancePlan plan;
  final bool enabled;
  final Map<MatrixReferenceKey, int> selected;
  final ValueChanged<bool> onToggle;
  final void Function(MatrixReferenceKey, int?) onSelect;

  @override
  Widget build(BuildContext context) {
    if (plan.choices.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        AppSwitch(
          value: enabled,
          labelKey: ProductVariantsKeys.inheritValues,
          onChanged: onToggle,
        ),
        if (enabled)
          for (final choice in plan.choices.entries)
            _choice(context, choice.key, choice.value),
      ],
    );
  }

  Widget _choice(
    BuildContext context,
    MatrixReferenceKey key,
    MatrixReferenceOptions choice,
  ) {
    final price = key.$1 == InheritanceMeasure.price;
    final measure = price
        ? ProductVariantsKeys.inheritPrice
        : ProductVariantsKeys.inheritCost;
    final name =
        choice.targetName ?? (price ? plan.references.priceList?.name : null);
    final title = name == null
        ? measure.tr(context: context)
        : ProductVariantsKeys.inheritReferenceFor.tr(
            context: context,
            namedArgs: {
              'measure': measure.tr(context: context),
              'target': name,
            },
          );
    if (choice.values.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText.raw(title, type: AppTextType.labelMedium),
          const AppText(ProductVariantsKeys.inheritMissing),
        ],
      );
    }
    if (choice.mode == VariantInheritanceMode.automatic) {
      final value = choice.values.values.single;
      return AppText.raw(
        (price
                ? ProductVariantsKeys.inheritUniformPrice
                : ProductVariantsKeys.inheritUniformCost)
            .tr(context: context, namedArgs: {'amount': value.amount}),
      );
    }
    return CoreEntityPickerField<int>.fromSource(
      key: ValueKey(key),
      label: title,
      source: EntityPickerSource(
        options: [
          AppEntityOption(
            value: MatrixReferenceOptions.noCopy,
            label: ProductVariantsKeys.inheritSkip.tr(context: context),
          ),
          for (final option in choice.values.entries)
            AppEntityOption(
              value: option.key,
              label: plan.references.skus[option.key] ?? option.value.amount,
              code: option.value.amount,
            ),
        ],
      ),
      selected: [?choice.selectedId(selected, key)],
      onChanged: (ids) => onSelect(key, ids.firstOrNull),
    );
  }
}
