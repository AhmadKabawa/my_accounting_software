import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_link_option.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_state.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_detail_section_helpers.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_size_groups_table.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/routing/size_systems_routes.dart';
import 'package:accounting_software/app/features/catalog/size_systems/shared/domain/size_status_filter.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/entity/size_system.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/entity/size_system_list_query.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/usecase/size_systems_use_cases.dart';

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
              ProductTypesKeys.addSizeGroupFromSystem,
              size: AppButtonSize.small,
              variant: AppButtonVariant.secondary,
              onPressed: () async {
                final system = await _pickSizeSystem(context);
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


Future<SizeSystem?> _pickSizeSystem(BuildContext context) async {
  final systemsFuture = sl<GetSizeSystemsUseCase>()(
    const SizeSystemListQuery(status: SizeStatusFilter.active, pageSize: 100),
  );
  return showDialog<SizeSystem>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const AppText(ProductTypesKeys.chooseSizeSystem),
      content: SizedBox(
        width: 420,
        child: FutureBuilder(
          future: systemsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final result = snapshot.data;
            if (result == null) {
              return const AppText(ProductTypesKeys.sizeSystemsLoadFailed);
            }
            return result.fold<Widget>(
              (failure) => InlineBanner(
                messageKey: failure.messageKey,
                variant: InlineBannerVariant.error,
              ),
              (page) => page.items.isEmpty
                  ? const AppEmptyState(
                      icon: AppIcons.info,
                      titleKey: ProductTypesKeys.noActiveSizeSystems,
                      descriptionKey:
                          ProductTypesKeys.noActiveSizeSystemsDescription,
                      compact: true,
                    )
                  : SearchableDropdown<SizeSystem>(
                      options: page.items,
                      labelKey: ProductTypesKeys.chooseSizeSystem,
                      optionLabel: (system) => system.name,
                      optionSubtitle: (system) => system.code,
                      value: null,
                      mode: SearchableDropdownMode.panel,
                      clearable: false,
                      onChanged: (system) {
                        if (system != null) {
                          Navigator.of(dialogContext).pop(system);
                        }
                      },
                    ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const AppText(ProductTypesKeys.cancel),
        ),
      ],
    ),
  );
}
