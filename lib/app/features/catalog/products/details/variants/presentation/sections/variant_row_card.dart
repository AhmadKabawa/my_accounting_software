import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/local_lookup_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import '../cubit/variant_draft.dart';
import '../cubit/variants_section_cubit.dart';
import '../cubit/variants_section_state.dart';
import '../localization/variants_keys.dart';

class VariantRowCard extends StatefulWidget {
  const VariantRowCard({super.key, required this.row, required this.state, required this.cubit, required this.readOnly});
  final VariantDraft row;
  final VariantsSectionState state;
  final VariantsSectionCubit cubit;
  final bool readOnly;

  @override
  State<VariantRowCard> createState() => _VariantRowCardState();
}

class _VariantRowCardState extends State<VariantRowCard> {
  late final TextEditingController _name = TextEditingController(text: widget.row.variantName);
  late final TextEditingController _sku = TextEditingController(text: widget.row.sku);

  @override
  void didUpdateWidget(covariant VariantRowCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.row.variantName != widget.row.variantName && _name.text != widget.row.variantName) _name.text = widget.row.variantName;
    if (oldWidget.row.sku != widget.row.sku && _sku.text != widget.row.sku) _sku.text = widget.row.sku;
  }

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final locked = widget.readOnly || row.isProtected;
    final colorKey = row.productColorId != null ? 'id:${row.productColorId}' : row.productColorTempId == null ? null : 'temp:${row.productColorTempId}';
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.xs,
            children: [
              Directionality(textDirection: TextDirection.ltr, child: AppText.raw(row.variantName.trim().isEmpty ? row.sku : row.variantName, type: AppTextType.titleSmall)),
              AppText(row.isActive ? ProductVariantsKeys.activeVariant : ProductVariantsKeys.inactiveVariant, type: AppTextType.bodySmall),
            ],
          ),
          if (row.isProtected) ...[
            SizedBox(height: context.ui.spacing.xs),
            InlineBanner(messageKey: ProductVariantsKeys.protectedVariant, variant: InlineBannerVariant.warning),
          ],
          SizedBox(height: context.ui.spacing.sm),
          AppEntityPicker<String>(
            label: ProductVariantsKeys.chooseColor.tr(context: context),
            options: [for (final color in widget.state.colors) AppEntityOption<String>(value: color.key, label: color.name)],
            selected: colorKey == null ? const [] : [colorKey],
            enabled: !locked,
            onChanged: (values) => widget.cubit.updateColor(row.key, values.isEmpty ? null : values.first),
          ),
          SizedBox(height: context.ui.spacing.sm),
          LocalLookupPickerField(
            spec: LookupFieldSpecs.size.copyWith(
              selectionMode: LookupFieldSelectionMode.single,
              clearMaxSelected: true,
            ),
            items: [
              for (final size in widget.state.sizes)
                CatalogLookup(id: size.id, name: size.name, code: size.code),
            ],
            value: row.sizeId == null ? const [] : [row.sizeId!],
            readOnly: locked,
            enabled: !locked,
            onChanged: (values) => widget.cubit.updateSize(
              row.key,
              values.isEmpty ? null : values.first,
            ),
          ),
          SizedBox(height: context.ui.spacing.sm),
          AppEntityPicker<int>(
            label: ProductVariantsKeys.chooseUnit.tr(context: context),
            options: [for (final unit in widget.state.units) AppEntityOption<int>(value: unit.id, label: unit.label)],
            selected: row.unitId == null ? const [] : [row.unitId!],
            enabled: !locked,
            onChanged: (values) => widget.cubit.updateUnit(row.key, values.isEmpty ? null : values.first),
          ),
          SizedBox(height: context.ui.spacing.sm),
          AppTextField(controller: _name, labelKey: ProductVariantsKeys.variantName, enabled: !locked, onChanged: (value) => widget.cubit.updateVariantName(row.key, value)),
          SizedBox(height: context.ui.spacing.sm),
          AppTextField(controller: _sku, labelKey: ProductVariantsKeys.manualSku, enabled: !locked, textDirection: TextDirection.ltr, onChanged: (value) => widget.cubit.updateSku(row.key, value)),
          SizedBox(height: context.ui.spacing.xs),
          AppText(row.isSkuManual ? ProductVariantsKeys.manualOverride : ProductVariantsKeys.generatedSku, type: AppTextType.bodySmall),
          AppText(row.isDefault ? ProductVariantsKeys.defaultVariant : ProductVariantsKeys.notSelected, type: AppTextType.bodySmall),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: AppRowActions(
              primary: [
                AppRowAction(icon: AppIcons.star, labelKey: ProductVariantsKeys.defaultVariant, iconColor: row.isDefault ? context.ui.theme.colors.primary : null, onPressed: locked ? null : () => widget.cubit.setDefault(row.key, !row.isDefault), disabledReasonKey: locked ? ProductVariantsKeys.protectedVariant : null),
                AppRowAction(icon: AppIcons.delete, labelKey: ProductVariantsKeys.removeVariant, destructive: true, onPressed: locked ? null : () => widget.cubit.toggleActive(row.key), disabledReasonKey: locked ? ProductVariantsKeys.protectedVariant : null),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _sku.dispose();
    super.dispose();
  }
}
