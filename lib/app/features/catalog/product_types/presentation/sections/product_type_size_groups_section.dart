import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_link_option.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_size_group_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_state.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_detail_section_helpers.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/routing/size_systems_routes.dart';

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
    final tableWidget = ProductTypeLinkDataTable<ProductTypeSizeGroupLink>(
      columns: [
        DataTableColumn(
          labelKey: ProductTypesKeys.sizeGroups,
          sortKey: 'name',
          priority: DataTableColumnPriority.primary,
          flex: 2,
          cellBuilder: (_, item) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText.raw(item.sizeGroupName),
              Directionality(
                textDirection: TextDirection.ltr,
                child: AppText.raw(
                  item.sizeGroupCode,
                  type: AppTextType.labelSmall,
                ),
              ),
            ],
          ),
        ),
        DataTableColumn(
          labelKey: ProductTypesKeys.sizeSystem,
          sortKey: 'system',
          cellBuilder: (_, item) => item.sizeSystemName == null
              ? const AppText(CommonKeys.noValue)
              : AppText.raw(item.sizeSystemName!),
        ),
        DataTableColumn(
          labelKey: ProductTypesKeys.gender,
          sortKey: 'gender',
          cellBuilder: (_, item) => item.genderName == null
              ? const AppText(CommonKeys.noValue)
              : AppText.raw(item.genderName!),
        ),
        DataTableColumn(
          labelKey: ProductTypesKeys.isDefault,
          cellBuilder: (_, item) => widget.canManage
              ? AppSwitch(
                  value: item.isDefault,
                  labelKey: ProductTypesKeys.isDefault,
                  onChanged:
                      widget.state.processing.contains('size-group-${item.id}')
                      ? null
                      : (value) =>
                            cubit.updateSizeGroup(link: item, isDefault: value),
                  loading: widget.state.processing.contains(
                    'size-group-${item.id}',
                  ),
                )
              : item.isDefault
              ? const AppBadge(
                  label: ProductTypesKeys.isDefault,
                  tone: AppBadgeTone.neutral,
                  size: AppBadgeSize.small,
                )
              : const AppText(ProductTypesKeys.notDefault),
        ),
        DataTableColumn(
          labelKey: ProductTypesKeys.sortOrder,
          sortKey: 'order',
          cellBuilder: (_, item) => AppText.raw(item.sortOrder.toString()),
        ),
      ],
      rows: widget.state.sizeGroups,
      searchText: (item) =>
          '${item.sizeGroupName} ${item.sizeGroupCode} ${item.sizeSystemName ?? ''} ${item.genderName ?? ''}',
      compare: (a, b, key) => switch (key) {
        'name' => a.sizeGroupName.compareTo(b.sizeGroupName),
        'system' => (a.sizeSystemName ?? '').compareTo(b.sizeSystemName ?? ''),
        'gender' => (a.genderName ?? '').compareTo(b.genderName ?? ''),
        'order' => a.sortOrder.compareTo(b.sortOrder),
        _ => 0,
      },
      onBulkRemove: widget.canManage
          ? (ids) => cubit.removeSizeGroups(ids.cast<int>().toSet())
          : null,
      rowId: (item) => item.id,
      rowActionsBuilder: widget.canManage
          ? (context, item) => AppIconButton(
              AppIcons.close,
              tooltipKey: ProductTypesKeys.removeLink,
              onPressed:
                  widget.state.processing.contains('size-group-${item.id}')
                  ? null
                  : () => confirmProductTypeSizeGroupRemoval(
                      context,
                      item,
                      cubit,
                    ),
            )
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
            SearchableDropdown<ProductTypeLinkOption>(
              options: options,
              labelKey: ProductTypesKeys.addSizeGroup,
              optionLabel: (item) => item.name,
              optionSubtitle: (item) => item.code,
              value: null,
              onChanged: (item) {
                if (item == null) return;
                cubit.addSizeGroup(
                  sizeGroupId: item.id,
                  genderId: _genderId,
                  isDefault: _default,
                );
                setState(() => _default = false);
              },
              mode: SearchableDropdownMode.panel,
              clearable: false,
              enabled: !widget.state.processing.contains('size-group-add'),
            ),
            context.ui.spacing.gap(AppSpacing.sm),
            if (widget.state.genderOptions.isNotEmpty)
              SearchableDropdown<ProductTypeLinkOption>(
                options: widget.state.genderOptions,
                labelKey: ProductTypesKeys.gender,
                optionLabel: (item) => item.name,
                value:
                    widget.state.genderOptions
                        .where((item) => item.id == _genderId)
                        .toList(growable: false)
                        .isEmpty
                    ? null
                    : widget.state.genderOptions
                          .where((item) => item.id == _genderId)
                          .first,
                onChanged: (item) => setState(() => _genderId = item?.id),
                mode: SearchableDropdownMode.panel,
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
              ProductTypesKeys.manageSizeSystems,
              size: AppButtonSize.small,
              variant: AppButtonVariant.secondary,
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
