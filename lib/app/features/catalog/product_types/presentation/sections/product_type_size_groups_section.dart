import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/catalog_entity_picker_field.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_link_option.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_state.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_detail_section_helpers.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_size_groups_table.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/routing/size_systems_routes.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/dialogs/product_type_size_system_picker.dart';

class ProductTypeSizeGroupsSection extends StatefulWidget {
  const ProductTypeSizeGroupsSection({
    super.key,
    required this.state,
    required this.canManage,
  });
  final ProductTypeDetailsLoaded state;
  final bool canManage;
  @override
  State<ProductTypeSizeGroupsSection> createState() =>
      _ProductTypeSizeGroupsSectionState();
}

class _ProductTypeSizeGroupsSectionState
    extends State<ProductTypeSizeGroupsSection> {
  int? _genderId;
  bool _default = false;

  @override
  Widget build(BuildContext context) {
    final linkedIds = widget.state.sizeGroups
        .map((item) => item.sizeGroupId)
        .toSet();
    final options = widget.state.sizeGroupOptions
        .where((item) => !linkedIds.contains(item.id))
        .toList(growable: false);
    final cubit = context.read<ProductTypeDetailsCubit>();
    const section = ProductTypeDetailsSection.sizeGroups;
    final optionState = widget.state.optionState(section);
    final sectionState = widget.state.section(section);
    final tableWidget = ProductTypeSizeGroupsTable(
      rows: widget.state.sizeGroups,
      canManage: widget.canManage,
      processing: widget.state.processing,
      onDefaultChanged: (item, value) =>
          cubit.updateSizeGroup(link: item, isDefault: value),
      onRemove: (item) =>
          confirmProductTypeSizeGroupRemoval(context, item, cubit),
      onBulkRemove: widget.canManage
          ? (ids) => cubit.removeSizeGroups(ids)
          : null,
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProductTypeSectionTitle(
            ProductTypesKeys.sizeGroups,
            widget.state.sizeGroups.length,
          ),
          if (sectionState.status == ProductTypeSectionStatus.loading ||
              sectionState.processingKeys.isNotEmpty)
            const LinearProgressIndicator(),
          if (sectionState.status == ProductTypeSectionStatus.failed &&
              sectionState.failure != null)
            InlineBanner(
              messageKey: sectionState.failure!.messageKey,
              variant: InlineBannerVariant.error,
            ),
          if (widget.canManage &&
              optionState.status == ProductTypeSectionStatus.loaded &&
              options.isNotEmpty) ...[
            CatalogEntityPickerField<int>(
              options: [
                for (final item in options)
                  AppEntityOption<int>(
                    value: item.id,
                    label: item.name,
                    code: item.code,
                    isActive: item.isActive,
                    data: item,
                  ),
              ],
              label: ProductTypesKeys.addSizeGroup.tr(context: context),
              clearable: false,
              enabled: !widget.state.processing.contains('size-group-add'),
              onChanged: (ids) {
                if (ids.isEmpty) return;
                cubit.addSizeGroup(
                  sizeGroupId: ids.first,
                  genderId: _genderId,
                  isDefault: _default,
                );
                setState(() => _default = false);
              },
            ),
            context.ui.spacing.gap(AppSpacing.sm),
            if (widget.state.genderOptions.isNotEmpty)
              CatalogEntityPickerField<int>(
                options: [
                  for (final item in widget.state.genderOptions)
                    AppEntityOption<int>(
                      value: item.id,
                      label: item.name,
                      code: item.code,
                      isActive: item.isActive,
                      data: item,
                    ),
                ],
                selected: _genderId == null ? const [] : [_genderId!],
                label: ProductTypesKeys.gender.tr(context: context),
                onChanged: (ids) => setState(
                  () => _genderId = ids.isEmpty ? null : ids.first,
                ),
              ),
            AppSwitch(
              value: _default,
              labelKey: ProductTypesKeys.isDefault,
              onChanged: (value) => setState(() => _default = value),
            ),
          ] else if (optionState.status == ProductTypeSectionStatus.loaded &&
              options.isEmpty &&
              widget.state.sizeGroups.isEmpty)
            const AppEmptyState(
              icon: AppIcons.info,
              titleKey: ProductTypesKeys.noSizeGroupOptions,
              descriptionKey: ProductTypesKeys.noSizeGroupOptionsDescription,
              compact: true,
            ),
          if (widget.canManage)
            AppButton(
              ProductTypesKeys.addSizeGroupFromSystem,
              size: AppButtonSize.small,
              variant: AppButtonVariant.secondary,
              onPressed: () async {
                final system = await pickProductTypeSizeSystem(context);
                if (!context.mounted || system == null) return;
                await context.push<void>(
                  SizeSystemsRoutes.groups(system.id),
                  extra: SizeRouteContext(systemName: system.name),
                );
                if (context.mounted) {
                  await cubit.loadOptions(
                    ProductTypeDetailsSection.sizeGroups,
                    force: true,
                  );
                }
              },
            ),
          if (widget.canManage)
            AppButton(
              ProductTypesKeys.manageSizeSystems,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: () async {
                await context.push<void>(SizeSystemsRoutes.sizeSystems.path);
                if (context.mounted) {
                  await cubit.loadOptions(
                    ProductTypeDetailsSection.sizeGroups,
                    force: true,
                  );
                }
              },
            ),
          context.ui.spacing.gap(AppSpacing.sm),
          if (optionState.status == ProductTypeSectionStatus.loading)
            const LinearProgressIndicator(),
          if (optionState.status == ProductTypeSectionStatus.failed &&
              optionState.failure != null)
            InlineBanner(
              messageKey: optionState.failure!.messageKey,
              variant: InlineBannerVariant.error,
            ),
          if (widget.state.sizeGroups.isEmpty &&
              optionState.status == ProductTypeSectionStatus.loaded &&
              options.isNotEmpty)
            const AppEmptyState(
              icon: AppIcons.catalog,
              titleKey: ProductTypesKeys.noSizeGroups,
              descriptionKey: ProductTypesKeys.noSizeGroupsDescription,
              compact: true,
            )
          else
            context.ui.grid.widget(
              mobile: (_) => tableWidget,
              tablet: (_) => tableWidget,
              desktop: (_) => tableWidget,
            ),
        ],
      ),
    );
  }
}
