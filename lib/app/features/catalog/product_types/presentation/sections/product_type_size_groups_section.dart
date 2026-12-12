import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_size_group_add_controls.dart';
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

class ProductTypeSizeGroupsSection extends StatelessWidget {
  const ProductTypeSizeGroupsSection({
    super.key,
    required this.state,
    required this.canManage,
  });

  final ProductTypeDetailsLoaded state;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductTypeDetailsCubit>();
    final links = [...state.sizeGroups]
      ..sort((a, b) {
        final order = a.sortOrder.compareTo(b.sortOrder);
        return order != 0 ? order : a.sizeGroupName.compareTo(b.sizeGroupName);
      });
    final linkedIds = links.map((item) => item.sizeGroupId).toSet();
    final options = state.sizeGroupOptions
        .where((item) => !linkedIds.contains(item.id))
        .toList(growable: false);
    final section = state.section(ProductTypeDetailsSection.sizeGroups);
    final optionState = state.optionState(ProductTypeDetailsSection.sizeGroups);

    final table = ProductTypeSizeGroupsTable(
      rows: links,
      canManage: canManage,
      processing: section.processingKeys,
      onDefaultChanged: (item, value) =>
          cubit.updateSizeGroup(link: item, isDefault: value),
      onRemove: (item) =>
          confirmProductTypeSizeGroupRemoval(context, item, cubit),
      onBulkRemove: canManage && section.processingKeys.isEmpty
          ? (ids) => cubit.removeSizeGroups(ids)
          : null,
    );
    final cards = ProductTypeLinkCards(
      rows: links,
      rowId: (item) => item.id,
      onBulkRemove: canManage
          ? (ids) => cubit.removeSizeGroups(ids.cast<int>())
          : null,
      itemBuilder: (context, item) => ProductTypeSizeGroupCard(
        link: item,
        canManage: canManage,
        processing: section.processingKeys.isNotEmpty,
        onDefaultChanged: (value) =>
            cubit.updateSizeGroup(link: item, isDefault: value),
        onRemove: () => confirmProductTypeSizeGroupRemoval(
          context,
          item,
          cubit,
        ),
      ),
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

    return ProductTypeLinkSection(
      titleKey: ProductTypesKeys.sizeGroups,
      countLabelKey: ProductTypesKeys.sizeGroupsCount,
      sectionState: section,
      optionState: optionState,
      canManage: canManage,
      hasAvailableOptions: options.isNotEmpty,
      noOptionsTitleKey: ProductTypesKeys.noSizeGroupOptions,
      noOptionsDescriptionKey: ProductTypesKeys.noSizeGroupOptionsDescription,
      noLinksTitleKey: ProductTypesKeys.noSizeGroups,
      noLinksDescriptionKey: ProductTypesKeys.noSizeGroupsDescription,
      picker: ProductTypeSizeGroupAddControls(
        state: state,
        cubit: cubit,
        options: options,
      ),
      manageAction: manage,
      rows: links,
      listBuilder: (_) => context.ui.grid.widget(
        mobile: (_) => cards,
        tablet: (_) => table,
        desktop: (_) => table,
      ),
    );
  }
}
