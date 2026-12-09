import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/catalog_entity_picker_field.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_attribute_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_link_option.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_state.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_detail_section_helpers.dart';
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
    final linkedIds = state.attributes.map((item) => item.attributeId).toSet();
    final options = state.attributeOptions
        .where((item) => !linkedIds.contains(item.id))
        .toList(growable: false);
    final cubit = context.read<ProductTypeDetailsCubit>();
    final optionState = state.optionState(ProductTypeDetailsSection.attributes);
    final sectionState = state.section(ProductTypeDetailsSection.attributes);
    final tableWidget = ProductTypeLinkDataTable<ProductTypeAttributeLink>(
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
          cellBuilder: (_, item) => AppText.raw(item.dataType),
        ),
        DataTableColumn(
          labelKey: ProductTypesKeys.isRequired,
          cellBuilder: (_, item) => canManage
              ? AppSwitch(
                  value: item.isRequired,
                  labelKey: ProductTypesKeys.isRequired,
                  onChanged:
                      state.processing.contains('attribute-${item.attributeId}')
                      ? null
                      : (value) =>
                            cubit.updateAttribute(item, isRequired: value),
                  loading: state.processing.contains(
                    'attribute-${item.attributeId}',
                  ),
                )
              : item.isRequired
              ? const AppBadge(
                  label: ProductTypesKeys.isRequired,
                  tone: AppBadgeTone.warning,
                  size: AppBadgeSize.small,
                )
              : const AppText(ProductTypesKeys.optional),
        ),
        DataTableColumn(
          labelKey: ProductTypesKeys.sortOrder,
          sortKey: 'order',
          cellBuilder: (_, item) => AppText.raw(item.sortOrder.toString()),
        ),
      ],
      rows: state.attributes,
      searchText: (item) => '${item.name} ${item.code} ${item.dataType}',
      compare: (a, b, key) => switch (key) {
        'name' => a.name.compareTo(b.name),
        'type' => a.dataType.compareTo(b.dataType),
        'order' => a.sortOrder.compareTo(b.sortOrder),
        _ => 0,
      },
      onBulkRemove: canManage
          ? (ids) => cubit.removeAttributes(ids.cast<int>().toSet())
          : null,
      rowId: (item) => item.attributeId,
      rowActionsBuilder: canManage
          ? (context, item) => AppIconButton(
              AppIcons.close,
              tooltipKey: ProductTypesKeys.removeLink,
              onPressed:
                  state.processing.contains('attribute-${item.attributeId}')
                  ? null
                  : () => confirmProductTypeLinkRemoval(
                      context,
                      () => cubit.removeAttribute(item),
                    ),
            )
          : null,
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProductTypeSectionTitle(
            ProductTypesKeys.attributes,
            state.attributes.length,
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
          if (canManage &&
              optionState.status == ProductTypeSectionStatus.loaded &&
              options.isNotEmpty)
            CatalogEntityPickerField<int>(
              options: [
                for (final item in options)
                  AppEntityOption<int>(
                    value: item.id,
                    label: item.name,
                    code: item.code,
                    subtitle: item.detail,
                    isActive: item.isActive,
                    data: item,
                  ),
              ],
              label: ProductTypesKeys.addAttribute.tr(context: context),
              clearable: false,
              enabled: !state.processing.contains('attribute-add'),
              onChanged: (ids) {
                if (ids.isNotEmpty) cubit.addAttribute(attributeId: ids.first);
              },
            )
          else if (optionState.status == ProductTypeSectionStatus.loaded &&
              options.isEmpty &&
              state.attributes.isEmpty)
            const AppEmptyState(
              icon: AppIcons.info,
              titleKey: ProductTypesKeys.noAttributesDefined,
              descriptionKey: ProductTypesKeys.noAttributesDefinedDescription,
              compact: true,
            ),
          if (canManage)
            AppButton(
              ProductTypesKeys.manageAttributes,
              size: AppButtonSize.small,
              variant: AppButtonVariant.secondary,
              onPressed: () async {
                await context.push<void>(AttributesRoutes.attributes.path);
                if (context.mounted) {
                  await cubit.loadOptions(
                    ProductTypeDetailsSection.attributes,
                    force: true,
                  );
                }
              },
            ),
          if (optionState.status == ProductTypeSectionStatus.loading)
            const LinearProgressIndicator(),
          if (optionState.status == ProductTypeSectionStatus.failed &&
              optionState.failure != null)
            InlineBanner(
              messageKey: optionState.failure!.messageKey,
              variant: InlineBannerVariant.error,
            ),
          context.ui.spacing.gap(AppSpacing.sm),
          if (state.attributes.isEmpty &&
              optionState.status == ProductTypeSectionStatus.loaded &&
              state.attributeOptions.isNotEmpty)
            const AppEmptyState(
              icon: AppIcons.catalog,
              titleKey: ProductTypesKeys.noAttributes,
              descriptionKey: ProductTypesKeys.noAttributesDescription,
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
