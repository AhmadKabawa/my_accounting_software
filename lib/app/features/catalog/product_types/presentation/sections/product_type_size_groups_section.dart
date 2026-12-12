import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_link_option_picker.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_state.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_detail_section_helpers.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_section.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_cards.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_size_groups_table.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_size_group_card.dart';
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
    final cubit = context.read<ProductTypeDetailsCubit>();
    final links = [...widget.state.sizeGroups]
      ..sort((a, b) {
        final order = a.sortOrder.compareTo(b.sortOrder);
        return order != 0 ? order : a.sizeGroupName.compareTo(b.sizeGroupName);
      });
    final linkedIds = links.map((item) => item.sizeGroupId).toSet();
    final options = widget.state.sizeGroupOptions
        .where((item) => !linkedIds.contains(item.id))
        .toList(growable: false);
    final section = widget.state.section(ProductTypeDetailsSection.sizeGroups);
    final optionState = widget.state.optionState(
      ProductTypeDetailsSection.sizeGroups,
    );

    final picker = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProductTypeLinkOptionPicker(
          options: options,
          label: ProductTypesKeys.addSizeGroup,
          enabled: !widget.state.processing.contains('size-group-add'),
          onSelected: (id) async {
            await cubit.addSizeGroup(
              sizeGroupId: id,
              genderId: _genderId,
              isDefault: _default,
            );
            final latest = cubit.state;
            if (mounted &&
                latest is ProductTypeDetailsLoaded &&
                latest.updateFailure == null) {
              setState(() {
                _genderId = null;
                _default = false;
              });
            }
          },
        ),
        context.ui.spacing.gap(AppSpacing.sm),
        AppText(ProductTypesKeys.nextAddSettings, type: AppTextType.labelMedium),
        context.ui.grid.widget(
          mobile: (_) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.state.genderOptions.isNotEmpty)
                ProductTypeLinkOptionPicker(
                  options: widget.state.genderOptions,
                  label: ProductTypesKeys.gender,
                  selected: _genderId == null ? const [] : [_genderId!],
                  clearable: true,
                  enabled: !widget.state.processing.contains('size-group-add'),
                  onSelectionChanged: (ids) => setState(
                    () => _genderId = ids.isEmpty ? null : ids.first,
                  ),
                ),
              AppSwitch(
                value: _default,
                labelKey: ProductTypesKeys.isDefault,
                onChanged: widget.state.processing.contains('size-group-add')
                    ? null
                    : (value) => setState(() => _default = value),
              ),
            ],
          ),
          tablet: (_) => Row(
            children: [
              if (widget.state.genderOptions.isNotEmpty)
                Expanded(
                  child: ProductTypeLinkOptionPicker(
                    options: widget.state.genderOptions,
                    label: ProductTypesKeys.gender,
                    selected: _genderId == null ? const [] : [_genderId!],
                    clearable: true,
                    enabled: !widget.state.processing.contains('size-group-add'),
                    onSelectionChanged: (ids) => setState(
                      () => _genderId = ids.isEmpty ? null : ids.first,
                    ),
                  ),
                ),
              if (widget.state.genderOptions.isNotEmpty)
                context.ui.spacing.gap(AppSpacing.sm),
              AppSwitch(
                value: _default,
                labelKey: ProductTypesKeys.isDefault,
                onChanged: widget.state.processing.contains('size-group-add')
                    ? null
                    : (value) => setState(() => _default = value),
              ),
            ],
          ),
          desktop: (_) => Row(
            children: [
              if (widget.state.genderOptions.isNotEmpty)
                Expanded(
                  child: ProductTypeLinkOptionPicker(
                    options: widget.state.genderOptions,
                    label: ProductTypesKeys.gender,
                    selected: _genderId == null ? const [] : [_genderId!],
                    clearable: true,
                    enabled: !widget.state.processing.contains('size-group-add'),
                    onSelectionChanged: (ids) => setState(
                      () => _genderId = ids.isEmpty ? null : ids.first,
                    ),
                  ),
                ),
              if (widget.state.genderOptions.isNotEmpty)
                context.ui.spacing.gap(AppSpacing.sm),
              AppSwitch(
                value: _default,
                labelKey: ProductTypesKeys.isDefault,
                onChanged: widget.state.processing.contains('size-group-add')
                    ? null
                    : (value) => setState(() => _default = value),
              ),
            ],
          ),
        ),
      ],
    );

    final manage = Wrap(
      spacing: context.ui.spacing.xs,
      children: [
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
      ],
    );

    final table = ProductTypeSizeGroupsTable(
      rows: links,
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
    final cards = ProductTypeLinkCards(
      rows: links,
      rowId: (item) => item.id,
      onBulkRemove: widget.canManage
          ? (ids) => cubit.removeSizeGroups(ids.cast<int>())
          : null,
      itemBuilder: (context, item) => ProductTypeSizeGroupCard(
        link: item,
        canManage: widget.canManage,
        processing: widget.state.processing.contains('size-group-${item.id}'),
        onDefaultChanged: (value) =>
            cubit.updateSizeGroup(link: item, isDefault: value),
        onRemove: () => confirmProductTypeSizeGroupRemoval(context, item, cubit),
      ),
    );

    return ProductTypeLinkSection(
      titleKey: ProductTypesKeys.sizeGroups,
      countLabelKey: ProductTypesKeys.sizeGroupsCount,
      count: links.length,
      sectionState: section,
      optionState: optionState,
      canManage: widget.canManage,
      hasLinks: links.isNotEmpty,
      hasAvailableOptions: options.isNotEmpty,
      noOptionsTitleKey: ProductTypesKeys.noSizeGroupOptions,
      noOptionsDescriptionKey: ProductTypesKeys.noSizeGroupOptionsDescription,
      noLinksTitleKey: ProductTypesKeys.noSizeGroups,
      noLinksDescriptionKey: ProductTypesKeys.noSizeGroupsDescription,
      picker: picker,
      manageAction: manage,
      links: context.ui.grid.widget(
        mobile: (_) => cards,
        tablet: (_) => table,
        desktop: (_) => table,
      ),
    );
  }
}
