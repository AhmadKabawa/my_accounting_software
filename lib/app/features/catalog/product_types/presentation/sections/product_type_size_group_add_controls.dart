import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_link_option.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_state.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_link_option_picker.dart';

class ProductTypeSizeGroupAddControls extends StatefulWidget {
  const ProductTypeSizeGroupAddControls({
    super.key,
    required this.state,
    required this.cubit,
    required this.options,
  });

  final ProductTypeDetailsLoaded state;
  final ProductTypeDetailsCubit cubit;
  final List<ProductTypeLinkOption> options;

  @override
  State<ProductTypeSizeGroupAddControls> createState() =>
      _ProductTypeSizeGroupAddControlsState();
}

class _ProductTypeSizeGroupAddControlsState
    extends State<ProductTypeSizeGroupAddControls> {
  int? _genderId;
  bool _default = false;

  Future<void> _add(int id) async {
    await widget.cubit.addSizeGroup(
      sizeGroupId: id,
      genderId: _genderId,
      isDefault: _default,
    );
    final latest = widget.cubit.state;
    if (!mounted ||
        latest is! ProductTypeDetailsLoaded ||
        latest.updateFailure != null) {
      return;
    }
    setState(() {
      _genderId = null;
      _default = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final section = widget.state.section(ProductTypeDetailsSection.sizeGroups);
    final enabled = section.status == ProductTypeSectionStatus.loaded &&
        section.processingKeys.isEmpty;
    final genderPicker = widget.state.genderOptions.isEmpty
        ? null
        : ProductTypeLinkOptionPicker(
            options: widget.state.genderOptions,
            label: ProductTypesKeys.gender,
            selected: _genderId == null ? const [] : [_genderId!],
            clearable: true,
            enabled: enabled,
            onSelectionChanged: (ids) => setState(
              () => _genderId = ids.isEmpty ? null : ids.first,
            ),
          );
    final defaultSwitch = AppSwitch(
      value: _default,
      labelKey: ProductTypesKeys.isDefault,
      onChanged: enabled ? (value) => setState(() => _default = value) : null,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProductTypeLinkOptionPicker(
          options: widget.options,
          label: ProductTypesKeys.addSizeGroup,
          enabled: enabled,
          onSelected: _add,
        ),
        context.ui.spacing.gap(AppSpacing.sm),
        AppText(ProductTypesKeys.nextAddSettings, type: AppTextType.labelMedium),
        context.ui.grid.widget(
          mobile: (_) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (genderPicker != null) genderPicker,
              defaultSwitch,
            ],
          ),
          tablet: (_) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (genderPicker != null) genderPicker,
              defaultSwitch,
            ],
          ),
          desktop: (_) => Row(
            children: [
              if (genderPicker != null) Expanded(child: genderPicker),
              if (genderPicker != null) context.ui.spacing.gap(AppSpacing.sm),
              defaultSwitch,
            ],
          ),
        ),
      ],
    );
  }
}
