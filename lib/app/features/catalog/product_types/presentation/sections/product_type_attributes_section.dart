import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_attribute_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_state.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_attribute_picker.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_attribute_labels.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_detail_section_helpers.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_data_table.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_cards.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_section.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/routing/attributes_routes.dart';

class ProductTypeAttributesSection extends StatelessWidget {
  const ProductTypeAttributesSection({
    super.key,
    required this.state,
    required this.canManage,
  });
  final ProductTypeDetailsLoaded state;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductTypeDetailsCubit>();
    final links = [...state.attributes]
      ..sort((a, b) {
        final order = a.sortOrder.compareTo(b.sortOrder);
        return order != 0 ? order : a.name.compareTo(b.name);
      });
    final linkedIds = links.map((item) => item.attributeId).toSet();
    final options = state.attributeOptions
        .where((item) => !linkedIds.contains(item.id))
        .toList(growable: false);
    final section = state.section(ProductTypeDetailsSection.attributes);
    final optionState = state.optionState(ProductTypeDetailsSection.attributes);

    Widget requiredControl(ProductTypeAttributeLink item) {
      final busy = state.processing.contains('attribute-${item.attributeId}') ||
          section.processingKeys.any((key) => key.startsWith('attribute-order-'));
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
        onChanged: busy ? null : (value) => cubit.updateAttribute(item, isRequired: value),
        loading: busy,
      );
    }

    final table = ProductTypeLinkDataTable<ProductTypeAttributeLink>(
      columns: [
        DataTableColumn(
          labelKey: ProductTypesKeys.attributes,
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
          labelKey: ProductTypesKeys.dataType,
          sortKey: 'type',
          cellBuilder: (_, item) => AppText.raw(attributeDataTypeLabel(context, item.dataType)),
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
      searchText: (item) => '${item.name} ${item.code} ${attributeDataTypeLabel(context, item.dataType)}',
      compare: (a, b, key) => switch (key) {
        'name' => a.name.compareTo(b.name),
        'type' => attributeDataTypeLabel(context, a.dataType).compareTo(attributeDataTypeLabel(context, b.dataType)),
        'order' => a.sortOrder.compareTo(b.sortOrder),
        _ => 0,
      },
      onBulkRemove: canManage
          ? (ids) => cubit.removeAttributes(ids.cast<int>().toSet())
          : null,
      rowId: (item) => item.attributeId,
      rowActionsBuilder: canManage
          ? (rowContext, item) {
              final index = links.indexOf(item);
              final busy = section.processingKeys.isNotEmpty;
              return Wrap(
                spacing: context.ui.spacing.xs,
                children: [
                  AppIconButton(
                    AppIcons.moveSortUp,
                    tooltipKey: ProductTypesKeys.moveAttributeUp,
                    onPressed: busy || index <= 0
                        ? null
                        : () => cubit.moveAttribute(item, moveUp: true),
                  ),
                  AppIconButton(
                    AppIcons.sortDescending,
                    tooltipKey: ProductTypesKeys.moveAttributeDown,
                    onPressed: busy || index == links.length - 1
                        ? null
                        : () => cubit.moveAttribute(item, moveUp: false),
                  ),
                  AppIconButton(
                    AppIcons.close,
                    tooltipKey: ProductTypesKeys.removeLink,
                    onPressed: busy
                        ? null
                        : () => confirmProductTypeLinkRemoval(
                            rowContext, () => cubit.removeAttribute(item),
                          ),
                  ),
                ],
              );
            }
          : null,
    );

    final cards = ProductTypeLinkCards(
      rows: links,
      rowId: (item) => item.attributeId,
      onBulkRemove: canManage
          ? (ids) => cubit.removeAttributes(ids.cast<int>().toSet())
          : null,
      itemBuilder: (context, item) {
        final index = links.indexOf(item);
        final typeKey = attributeDataTypeKey(item.dataType);
        final busy = section.processingKeys.isNotEmpty;
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText.raw(item.name, type: AppTextType.titleSmall),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: AppText.raw(item.code, type: AppTextType.labelSmall),
                        ),
                      ],
                    ),
                  ),
                  if (typeKey != null)
                    AppBadge(label: typeKey, size: AppBadgeSize.small)
                  else
                    AppText.raw(attributeDataTypeLabel(context, item.dataType)),
                ],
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
                      tooltipKey: ProductTypesKeys.moveAttributeUp,
                      onPressed: busy || index <= 0
                          ? null
                          : () => cubit.moveAttribute(item, moveUp: true),
                    ),
                    AppIconButton(
                      AppIcons.sortDescending,
                      tooltipKey: ProductTypesKeys.moveAttributeDown,
                      onPressed: busy || index == links.length - 1
                          ? null
                          : () => cubit.moveAttribute(item, moveUp: false),
                    ),
                    AppIconButton(
                      AppIcons.close,
                      tooltipKey: ProductTypesKeys.removeLink,
                      onPressed: busy
                          ? null
                          : () => confirmProductTypeLinkRemoval(
                              context, () => cubit.removeAttribute(item),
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
      titleKey: ProductTypesKeys.attributes,
      countLabelKey: ProductTypesKeys.attributesCount,
      count: links.length,
      sectionState: section,
      optionState: optionState,
      canManage: canManage,
      hasLinks: links.isNotEmpty,
      hasAvailableOptions: options.isNotEmpty,
      noOptionsTitleKey: ProductTypesKeys.noAttributesDefined,
      noOptionsDescriptionKey: ProductTypesKeys.noAttributesDefinedDescription,
      noLinksTitleKey: ProductTypesKeys.noAttributes,
      noLinksDescriptionKey: ProductTypesKeys.noAttributesDescription,
      picker: ProductTypeAttributePicker(
        options: options,
        cubit: cubit,
        enabled: !state.processing.contains('attribute-add'),
        onSelectedMany: cubit.addAttributes,
      ),
      manageAction: AppButton(
        ProductTypesKeys.manageAttributes,
        size: AppButtonSize.small,
        variant: AppButtonVariant.secondary,
        onPressed: () async {
          await context.push<void>(AttributesRoutes.attributes.path);
          if (context.mounted) {
            await cubit.loadOptions(ProductTypeDetailsSection.attributes, force: true);
          }
        },
      ),
      links: context.ui.grid.widget(
        mobile: (_) => cards,
        tablet: (_) => table,
        desktop: (_) => table,
      ),
    );
  }
}
