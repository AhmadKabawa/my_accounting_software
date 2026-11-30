import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_cards.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_link_option.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_option_set_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_state.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_detail_section_helpers.dart';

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
    final linkedIds = state.optionSets.map((item) => item.optionSetId).toSet();
    final options = state.optionSetOptions
        .where((item) => !linkedIds.contains(item.id))
        .toList(growable: false);
    final cubit = context.read<ProductTypeDetailsCubit>();
    final optionState = state.optionState(ProductTypeDetailsSection.optionSets);
    final sectionState = state.section(ProductTypeDetailsSection.optionSets);
    final tableWidget = AppDataTable<ProductTypeOptionSetLink>(
      columns: [
        DataTableColumn(
          labelKey: ProductTypesKeys.optionSets,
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
          cellBuilder: (_, item) => canManage
              ? AppSwitch(
                  value: item.isRequired,
                  labelKey: ProductTypesKeys.isRequired,
                  onChanged:
                      state.processing.contains(
                        'option-set-${item.optionSetId}',
                      )
                      ? null
                      : (value) =>
                            cubit.updateOptionSet(item, isRequired: value),
                  loading: state.processing.contains(
                    'option-set-${item.optionSetId}',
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
          cellBuilder: (_, item) => AppText.raw(item.sortOrder.toString()),
        ),
      ],
      rows: state.optionSets,
      rowId: (item) => item.optionSetId,
      rowActionsBuilder: canManage
          ? (context, item) => AppIconButton(
              AppIcons.close,
              tooltipKey: ProductTypesKeys.removeLink,
              onPressed:
                  state.processing.contains('option-set-${item.optionSetId}')
                  ? null
                  : () => confirmProductTypeLinkRemoval(
                      context,
                      () => cubit.removeOptionSet(item),
                    ),
            )
          : null,
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProductTypeSectionTitle(
            ProductTypesKeys.optionSets,
            state.optionSets.length,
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
            SearchableDropdown<ProductTypeLinkOption>(
              options: options,
              labelKey: ProductTypesKeys.addOptionSet,
              optionLabel: (item) => item.name,
              optionSubtitle: (item) => item.code,
              value: null,
              onChanged: (item) {
                if (item != null) cubit.addOptionSet(optionSetId: item.id);
              },
              mode: SearchableDropdownMode.panel,
              clearable: false,
              enabled: !state.processing.contains('option-set-add'),
            )
          else if (optionState.status == ProductTypeSectionStatus.loaded &&
              options.isEmpty &&
              state.optionSets.isEmpty)
            const AppEmptyState(
              icon: AppIcons.info,
              titleKey: ProductTypesKeys.noOptionSetOptions,
              descriptionKey: ProductTypesKeys.noOptionSetOptionsDescription,
              compact: true,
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
          if (state.optionSets.isEmpty &&
              optionState.status == ProductTypeSectionStatus.loaded &&
              state.optionSetOptions.isNotEmpty)
            const AppEmptyState(
              icon: AppIcons.catalog,
              titleKey: ProductTypesKeys.noOptionSets,
              descriptionKey: ProductTypesKeys.noOptionSetsDescription,
              compact: true,
            )
          else
            context.ui.grid.widget(
              mobile: (context) =>
                  ProductTypeLinkCards<ProductTypeOptionSetLink>(
                    rows: state.optionSets,
                    itemBuilder: (context, item) => AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppText.raw(item.name, type: AppTextType.titleSmall),
                          AppText.raw(item.code, type: AppTextType.labelSmall),
                          if (canManage)
                            AppSwitch(
                              value: item.isRequired,
                              labelKey: ProductTypesKeys.isRequired,
                              onChanged:
                                  state.processing.contains(
                                    'option-set-${item.optionSetId}',
                                  )
                                  ? null
                                  : (value) => cubit.updateOptionSet(
                                      item,
                                      isRequired: value,
                                    ),
                              loading: state.processing.contains(
                                'option-set-${item.optionSetId}',
                              ),
                            )
                          else if (item.isRequired)
                            const AppBadge(
                              label: ProductTypesKeys.isRequired,
                              tone: AppBadgeTone.warning,
                              size: AppBadgeSize.small,
                            )
                          else
                            const AppText(ProductTypesKeys.optional),
                          AppText(
                            ProductTypesKeys.sortOrder,
                            type: AppTextType.labelSmall,
                          ),
                          AppText.raw(
                            item.sortOrder.toString(),
                            type: AppTextType.bodySmall,
                          ),
                          if (canManage)
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: AppIconButton(
                                AppIcons.close,
                                tooltipKey: ProductTypesKeys.removeLink,
                                onPressed:
                                    state.processing.contains(
                                      'option-set-${item.optionSetId}',
                                    )
                                    ? null
                                    : () => confirmProductTypeLinkRemoval(
                                        context,
                                        () => cubit.removeOptionSet(item),
                                      ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              tablet: (_) => tableWidget,
              desktop: (_) => tableWidget,
            ),
        ],
      ),
    );
  }
}
