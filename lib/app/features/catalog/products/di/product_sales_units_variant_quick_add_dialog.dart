import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/localization/variants_keys.dart';

Future<void> showProductSalesUnitsVariantQuickAddDialog(
  BuildContext context, {
  required VariantsSectionCubit cubit,
}) async {
  await showAppFormDialog<bool>(
    context,
    (_) => _ProductSalesUnitsVariantQuickAddForm(cubit: cubit),
    sheetOnTablet: true,
  );
}

class _ProductSalesUnitsVariantQuickAddForm extends StatefulWidget {
  const _ProductSalesUnitsVariantQuickAddForm({required this.cubit});

  final VariantsSectionCubit cubit;

  @override
  State<_ProductSalesUnitsVariantQuickAddForm> createState() =>
      _ProductSalesUnitsVariantQuickAddFormState();
}

class _ProductSalesUnitsVariantQuickAddFormState
    extends State<_ProductSalesUnitsVariantQuickAddForm> {
  String? _colorKey;
  int? _sizeId;
  AppKey? _error;

  Future<void> _save() async {
    final cubit = widget.cubit;
    cubit.selectColorForNew(_colorKey);
    cubit.selectSizeForNew(_sizeId);
    if (!cubit.addSelectedVariant()) {
      setState(() => _error = ProductVariantsKeys.duplicateCombination);
      return;
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.cubit.state;
    return AppFormDialog(
      titleKey: ProductVariantsKeys.addVariant,
      onSave: _save,
      saveEnabled: _colorKey != null && _sizeId != null,
      dirty: _colorKey != null || _sizeId != null,
      errorKey: _error,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppText(ProductVariantsKeys.chooseColor),
          SizedBox(height: context.ui.spacing.xs),
          AppChipSelect<String>(
            multiple: false,
            options: [
              for (final color in state.colors)
                AppChipOption(value: color.key, label: color.name),
            ],
            selected: _colorKey == null ? {} : {_colorKey!},
            onChanged: (values) => setState(() {
              _colorKey = values.isEmpty ? null : values.first;
              _error = null;
            }),
          ),
          SizedBox(height: context.ui.spacing.md),
          const AppText(ProductVariantsKeys.chooseSize),
          SizedBox(height: context.ui.spacing.xs),
          AppChipSelect<int>(
            multiple: false,
            options: [
              for (final size in state.sizes)
                AppChipOption(value: size.id, label: size.name),
            ],
            selected: _sizeId == null ? {} : {_sizeId!},
            onChanged: (values) => setState(() {
              _sizeId = values.isEmpty ? null : values.first;
              _error = null;
            }),
          ),
          if (state.colors.isEmpty) ...[
            SizedBox(height: context.ui.spacing.xs),
            const AppText(ProductVariantsKeys.noColors),
          ],
          if (state.sizes.isEmpty) ...[
            SizedBox(height: context.ui.spacing.xs),
            const AppText(ProductVariantsKeys.noSizes),
          ],
        ],
      ),
    );
  }
}
