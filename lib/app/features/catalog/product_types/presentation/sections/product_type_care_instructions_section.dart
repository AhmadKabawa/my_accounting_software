import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/care_type_presentation.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_care_instruction_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_link_option.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_state.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_cards.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_detail_section_helpers.dart';

class ProductTypeCareInstructionsSection extends StatelessWidget {
  const ProductTypeCareInstructionsSection({
    super.key,
    required this.state,
    required this.canManage,
  });

  final ProductTypeDetailsLoaded state;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductTypeDetailsCubit>();
    final links = [...state.careInstructions]
      ..sort((a, b) {
        final byOrder = a.sortOrder.compareTo(b.sortOrder);
        return byOrder != 0
            ? byOrder
            : a.careInstruction.id.compareTo(b.careInstruction.id);
      });
    final linkedIds = links.map((item) => item.careInstruction.id).toSet();
    final options = state.careInstructionOptions
        .where((item) => !linkedIds.contains(item.id))
        .toList(growable: false);
    final section = state.section(ProductTypeDetailsSection.careInstructions);
    final optionState = state.optionState(ProductTypeDetailsSection.careInstructions);

    final tableWidget = AppDataTable<ProductTypeCareInstructionLink>(
              columns: [
                DataTableColumn(
                  labelKey: ProductTypesKeys.careInstructions,
                  priority: DataTableColumnPriority.primary,
                  flex: 2,
                  cellBuilder: (_, item) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText.raw(item.careInstruction.name),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: AppText.raw(
                          item.careInstruction.code,
                          type: AppTextType.labelSmall,
                        ),
                      ),
                    ],
                  ),
                ),
                DataTableColumn(
                  labelKey: ProductTypesKeys.careType,
                  cellBuilder: (_, item) =>
                      AppText(careTypeLabel(item.careInstruction.careType)),
                ),
                DataTableColumn(
                  labelKey: ProductTypesKeys.isRequired,
                  cellBuilder: (_, item) => item.isRequired
                      ? const AppBadge(
                          label: ProductTypesKeys.isRequired,
                          tone: AppBadgeTone.warning,
                          size: AppBadgeSize.small,
                        )
                      : const AppText(ProductTypesKeys.optional),
                ),
                DataTableColumn(
                  labelKey: ProductTypesKeys.sortOrder,
                  cellBuilder: (_, item) =>
                      AppText.raw(item.sortOrder.toString()),
                ),
              ],
              rows: links,
              rowId: (item) => item.careInstruction.id,
              rowActionsBuilder: canManage
                  ? (rowContext, item) {
                      final busy = section.processingKeys.contains(
                        'care-instruction-${item.careInstruction.id}',
                      );
                      final index = links.indexOf(item);
                      return Wrap(
                        spacing: context.ui.spacing.xs,
                        children: [
                          AppSwitch(
                            value: item.isRequired,
                            labelKey: ProductTypesKeys.isRequired,
                            onChanged: busy
                                ? null
                                : (value) => cubit.updateCareInstruction(
                                      item,
                                      isRequired: value,
                                    ),
                            loading: busy,
                          ),
                          AppIconButton(
                            AppIcons.moveSortUp,
                            tooltipKey: ProductTypesKeys.moveCareInstructionUp,
                            onPressed: busy || index == 0
                                ? null
                                : () => cubit.moveCareInstruction(item, moveUp: true),
                          ),
                          AppIconButton(
                            AppIcons.sortDescending,
                            tooltipKey: ProductTypesKeys.moveCareInstructionDown,
                            onPressed: busy || index == links.length - 1
                                ? null
                                : () => cubit.moveCareInstruction(item, moveUp: false),
                          ),
                          AppIconButton(
                            AppIcons.close,
                            tooltipKey: ProductTypesKeys.removeLink,
                            onPressed: busy
                                ? null
                                : () => confirmProductTypeLinkRemoval(
                                      rowContext,
                                      () => cubit.removeCareInstruction(item),
                                    ),
                          ),
                        ],
                      );
                    }
                  : null,
            );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProductTypeSectionTitle(ProductTypesKeys.careInstructions, links.length),
          if (section.status == ProductTypeSectionStatus.loading)
            const LinearProgressIndicator(),
          if (section.status == ProductTypeSectionStatus.failed &&
              section.failure != null)
            InlineBanner(
              messageKey: section.failure!.messageKey,
              variant: InlineBannerVariant.error,
            ),
          if (canManage && optionState.status == ProductTypeSectionStatus.loading)
            const LinearProgressIndicator(),
          if (canManage && optionState.status == ProductTypeSectionStatus.failed &&
              optionState.failure != null)
            InlineBanner(
              messageKey: optionState.failure!.messageKey,
              variant: InlineBannerVariant.error,
            ),
          if (canManage && optionState.status == ProductTypeSectionStatus.loaded &&
              (options.isNotEmpty || links.isNotEmpty))
            SearchableDropdown<ProductTypeLinkOption>(
              options: options,
              labelKey: ProductTypesKeys.addCareInstruction,
              optionLabel: (item) => item.name,
              optionSubtitle: (item) => item.code,
              value: null,
              onChanged: (item) {
                if (item != null) cubit.addCareInstruction(
                  careInstructionId: item.id,
                );
              },
              mode: SearchableDropdownMode.panel,
              clearable: false,
            ),
          if (optionState.status == ProductTypeSectionStatus.loaded &&
              options.isEmpty && links.isEmpty)
            const AppEmptyState(
              icon: AppIcons.info,
              titleKey: ProductTypesKeys.noCareInstructionOptions,
              descriptionKey: ProductTypesKeys.noCareInstructionOptionsDescription,
              compact: true,
            ),
          if (links.isEmpty && optionState.status == ProductTypeSectionStatus.loaded &&
              options.isNotEmpty)
            const AppEmptyState(
              icon: AppIcons.careInstructions,
              titleKey: ProductTypesKeys.noCareInstructions,
              descriptionKey: ProductTypesKeys.noCareInstructionsDescription,
              compact: true,
            ),
          if (links.isNotEmpty)
            context.ui.grid.widget(
              mobile: (context) => ProductTypeLinkCards<ProductTypeCareInstructionLink>(
                rows: links,
                itemBuilder: (context, item) {
                  final index = links.indexOf(item);
                  final busy = section.processingKeys.contains('care-instruction-${item.careInstruction.id}');
                  return AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppText.raw(item.careInstruction.name, type: AppTextType.titleSmall),
                        AppText.raw(item.careInstruction.code, type: AppTextType.labelSmall),
                        AppText(careTypeLabel(item.careInstruction.careType)),
                        AppSwitch(
                          value: item.isRequired,
                          labelKey: ProductTypesKeys.isRequired,
                          onChanged: !canManage || busy ? null : (value) => cubit.updateCareInstruction(item, isRequired: value),
                          loading: busy,
                        ),
                        AppText.raw(item.sortOrder.toString(), type: AppTextType.bodySmall),
                        if (canManage)
                          Wrap(
                            alignment: WrapAlignment.end,
                            children: [
                              AppIconButton(
                                AppIcons.moveSortUp,
                                tooltipKey: ProductTypesKeys.moveCareInstructionUp,
                                onPressed: busy || index == 0 ? null : () => cubit.moveCareInstruction(item, moveUp: true),
                              ),
                              AppIconButton(
                                AppIcons.sortDescending,
                                tooltipKey: ProductTypesKeys.moveCareInstructionDown,
                                onPressed: busy || index == links.length - 1 ? null : () => cubit.moveCareInstruction(item, moveUp: false),
                              ),
                              AppIconButton(
                                AppIcons.close,
                                tooltipKey: ProductTypesKeys.removeLink,
                                onPressed: busy ? null : () => confirmProductTypeLinkRemoval(context, () => cubit.removeCareInstruction(item)),
                              ),
                            ],
                          ),
                      ],
                    ),
                  );
                },
              ),
              tablet: (_) => tableWidget,
              desktop: (_) => tableWidget,
            ),
          if (!canManage && links.isEmpty)
            const AppEmptyState(
              icon: AppIcons.careInstructions,
              titleKey: ProductTypesKeys.noCareInstructions,
              descriptionKey: ProductTypesKeys.noCareInstructionsDescription,
              compact: true,
            ),
        ],
      ),
    );
  }
}
