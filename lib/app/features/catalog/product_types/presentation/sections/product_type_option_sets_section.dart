import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/option_sets/presentation/dialogs/option_set_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/option_sets/presentation/localization/option_sets_keys.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_option_set_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_state.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_link_option_picker.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_detail_section_helpers.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_data_table.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_cards.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_section.dart';
import 'package:accounting_software/app/features/catalog/option_sets/presentation/routing/option_sets_routes.dart';

class ProductTypeOptionSetsSection extends StatelessWidget {
  const ProductTypeOptionSetsSection({
    super.key,
    required this.state,
    required this.canManage,
  });
  final ProductTypeDetailsLoaded state;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductTypeDetailsCubit>();
    final links = [...state.optionSets]
      ..sort((a, b) {
        final order = a.sortOrder.compareTo(b.sortOrder);
        return order != 0 ? order : a.name.compareTo(b.name);
      });
    final linkedIds = links.map((item) => item.optionSetId).toSet();
    final options = state.optionSetOptions
        .where((item) => !linkedIds.contains(item.id))
        .toList(growable: false);
    final section = state.section(ProductTypeDetailsSection.optionSets);
    final optionState = state.optionState(ProductTypeDetailsSection.optionSets);

    Widget requiredControl(ProductTypeOptionSetLink item) {
      final busy = section.processingKeys.isNotEmpty;
      if (!canManage) {
        return item.isRequired
            ? const AppBadge(
                label: ProductTypesKeys.isRequired,
                tone: AppBadgeTone.warning,
                size: AppBadgeSize.small,
              )
            : const AppText(ProductTypesKeys.optional);
      }
      return AppSwitch(
        value: item.isRequired,
        labelKey: ProductTypesKeys.isRequired,
        onChanged: busy
            ? null
            : (value) => cubit.updateOptionSet(item, isRequired: value),
        loading: busy,
      );
    }

    final table = ProductTypeLinkDataTable<ProductTypeOptionSetLink>(
      columns: [
        DataTableColumn(
          labelKey: ProductTypesKeys.optionSets,
          sortKey: 'name',
          priority: DataTableColumnPriority.primary,
          flex: 2,
          cellBuilder: (_, item) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText.raw(item.name),
              Directionality(
                textDirection: TextDirection.ltr,
                child: AppText.raw(item.code, type: AppTextType.labelSmall),
              ),
            ],
          ),
        ),
        DataTableColumn(
          labelKey: ProductTypesKeys.isRequired,
          cellBuilder: (_, item) => requiredControl(item),
        ),
        DataTableColumn(
          labelKey: ProductTypesKeys.sortOrder,
          sortKey: 'order',
          cellBuilder: (_, item) => AppText.raw(item.sortOrder.toString()),
        ),
      ],
      rows: links,
      searchText: (item) => '${item.name} ${item.code}',
      compare: (a, b, key) => switch (key) {
        'name' => a.name.compareTo(b.name),
        'order' =>
          a.sortOrder.compareTo(b.sortOrder) != 0
              ? a.sortOrder.compareTo(b.sortOrder)
              : a.name.compareTo(b.name),
        _ => 0,
      },
      onBulkRemove: canManage && section.processingKeys.isEmpty
          ? (ids) => cubit.removeOptionSets(ids.cast<int>().toSet())
          : null,
      rowId: (item) => item.optionSetId,
      rowActionsBuilder: canManage
          ? (rowContext, item) {
              final index = links.indexOf(item);
              final busy = section.processingKeys.isNotEmpty;
              return Wrap(
                spacing: context.ui.spacing.xs,
                children: [
                  AppIconButton(
                    AppIcons.moveSortUp,
                    tooltipKey: ProductTypesKeys.moveOptionSetUp,
                    onPressed: busy || index <= 0
                        ? null
                        : () => cubit.moveOptionSet(item, moveUp: true),
                  ),
                  AppIconButton(
                    AppIcons.moveSortDown,
                    tooltipKey: ProductTypesKeys.moveOptionSetDown,
                    onPressed: busy || index == links.length - 1
                        ? null
                        : () => cubit.moveOptionSet(item, moveUp: false),
                  ),
                  AppIconButton(
                    AppIcons.close,
                    tooltipKey: ProductTypesKeys.removeLink,
                    onPressed: busy
                        ? null
                        : () => confirmProductTypeLinkRemoval(
                            rowContext,
                            () => cubit.removeOptionSet(item),
                          ),
                  ),
                ],
              );
            }
          : null,
    );

    final cards = ProductTypeLinkCards(
      rows: links,
      searchText: (item) => '${item.name} ${item.code}',
      rowId: (item) => item.optionSetId,
      onBulkRemove: canManage && section.processingKeys.isEmpty
          ? (ids) => cubit.removeOptionSets(ids.cast<int>().toSet())
          : null,
      itemBuilder: (context, item) {
        final index = links.indexOf(item);
        final busy = section.processingKeys.isNotEmpty;
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppText.raw(item.name, type: AppTextType.titleSmall),
              Directionality(
                textDirection: TextDirection.ltr,
                child: AppText.raw(item.code, type: AppTextType.labelSmall),
              ),
              context.ui.spacing.gap(AppSpacing.sm),
              requiredControl(item),
              if (canManage)
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: context.ui.spacing.xs,
                  children: [
                    AppIconButton(
                      AppIcons.moveSortUp,
                      tooltipKey: ProductTypesKeys.moveOptionSetUp,
                      onPressed: busy || index <= 0
                          ? null
                          : () => cubit.moveOptionSet(item, moveUp: true),
                    ),
                    AppIconButton(
                      AppIcons.moveSortDown,
                      tooltipKey: ProductTypesKeys.moveOptionSetDown,
                      onPressed: busy || index == links.length - 1
                          ? null
                          : () => cubit.moveOptionSet(item, moveUp: false),
                    ),
                    AppIconButton(
                      AppIcons.close,
                      tooltipKey: ProductTypesKeys.removeLink,
                      onPressed: busy
                          ? null
                          : () => confirmProductTypeLinkRemoval(
                              context,
                              () => cubit.removeOptionSet(item),
                            ),
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );

    return ProductTypeLinkSection(
      sectionState: section,
      optionState: optionState,
      canManage: canManage,
      hasAvailableOptions: options.isNotEmpty,
      noOptionsTitleKey: ProductTypesKeys.noOptionSetOptions,
      noOptionsDescriptionKey: ProductTypesKeys.noOptionSetOptionsDescription,
      noLinksTitleKey: ProductTypesKeys.noOptionSets,
      noLinksDescriptionKey: ProductTypesKeys.noOptionSetsDescription,
      picker: ProductTypeLinkOptionPicker(
        options: options,
        label: ProductTypesKeys.addOptionSet,
        enabled: section.processingKeys.isEmpty,
        selectionMode: AppEntitySelectionMode.multi,
        onSelectedMany: cubit.addOptionSets,
        buttonTrigger: true,
        detailLabel: OptionSetsKeys.selectionType,
        formatDetail: (type) => switch (type) {
          'single' => OptionSetsKeys.single.tr(context: context),
          'multiple' => OptionSetsKeys.multiple.tr(context: context),
          _ => type,
        },
        quickAdd: productTypeLinkQuickAdd(
          label: OptionSetsKeys.add.tr(context: context),
          cubit: cubit,
          section: ProductTypeDetailsSection.optionSets,
          create: (pickerContext, name) =>
              showOptionSetQuickCreate(pickerContext, initialName: name),
        ),
        manageAction: (
          label: ProductTypesKeys.manageOptionSets,
          onPressed: () async {
            await context.push<void>(OptionSetsRoutes.optionSets.path);
            if (context.mounted) {
              await cubit.loadOptions(
                ProductTypeDetailsSection.optionSets,
                force: true,
              );
            }
          },
        ),
      ),
      rows: links,
      listBuilder: (_) => context.ui.grid.widget(
        mobile: (_) => cards,
        tablet: (_) => table,
        desktop: (_) => table,
      ),
    );
  }
}
