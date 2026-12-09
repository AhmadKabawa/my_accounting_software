import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../cubit/variants_section_cubit.dart';
import '../cubit/variants_section_state.dart';
import '../localization/variants_keys.dart';

class VariantCreatePanel extends StatelessWidget {
  const VariantCreatePanel({super.key, required this.state, required this.cubit, required this.enabled});
  final VariantsSectionState state;
  final VariantsSectionCubit cubit;
  final bool enabled;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(ProductVariantsKeys.chooseColor, type: AppTextType.titleSmall),
          if (state.colors.isEmpty)
            AppText(ProductVariantsKeys.noColors, type: AppTextType.bodySmall)
          else
            AppChipSelect<String>(
              options: [for (final color in state.colors) AppChipOption(value: color.key, label: color.name)],
              selected: state.selectedColorKey == null ? const {} : {state.selectedColorKey!},
              multiple: false,
              searchable: true,
              enabled: enabled,
              onChanged: (values) => cubit.selectColorForNew(values.isEmpty ? null : values.first),
            ),
          SizedBox(height: context.ui.spacing.md),
          AppText(ProductVariantsKeys.chooseSize, type: AppTextType.titleSmall),
          if (state.sizes.isEmpty)
            AppText(ProductVariantsKeys.noSizes, type: AppTextType.bodySmall)
          else
            AppChipSelect<int>(
              options: [for (final size in state.sizes) AppChipOption(value: size.id, label: size.name)],
              selected: state.selectedSizeId == null ? const {} : {state.selectedSizeId!},
              multiple: false,
              searchable: true,
              enabled: enabled,
              onChanged: (values) => cubit.selectSizeForNew(values.isEmpty ? null : values.first),
            ),
          SizedBox(height: context.ui.spacing.md),
          AppText(ProductVariantsKeys.chooseUnit, type: AppTextType.titleSmall),
          if (state.units.isEmpty)
            AppText(ProductVariantsKeys.noUnits, type: AppTextType.bodySmall)
          else
            AppChipSelect<int>(
              options: [for (final unit in state.units) AppChipOption(value: unit.id, label: unit.label)],
              selected: state.selectedUnitId == null ? const {} : {state.selectedUnitId!},
              multiple: false,
              searchable: true,
              enabled: enabled,
              onChanged: (values) => cubit.selectUnitForNew(values.isEmpty ? null : values.first),
            ),
          SizedBox(height: context.ui.spacing.md),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: AppButton(ProductVariantsKeys.addVariant, onPressed: enabled ? cubit.addSelectedVariant : null, icon: AppIcons.add),
          ),
        ],
    ),
  );
}
