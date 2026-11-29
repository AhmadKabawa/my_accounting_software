import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/care_type_presentation.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_care_instruction_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_state.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_detail_section_helpers.dart';

/// Product-type care instructions are intentionally read-only here.
/// The master records are maintained in the Care Instructions feature.
class ProductTypeCareInstructionsSection extends StatelessWidget {
  const ProductTypeCareInstructionsSection({super.key, required this.state});

  final ProductTypeDetailsLoaded state;

  @override
  Widget build(BuildContext context) {
    final links = state.careInstructions
        .whereType<ProductTypeCareInstructionLink>()
        .toList(growable: false);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProductTypeSectionTitle(
            ProductTypesKeys.careInstructions,
            links.length,
          ),
          if (links.isEmpty)
            const AppEmptyState(
              icon: AppIcons.careInstructions,
              titleKey: ProductTypesKeys.noCareInstructions,
              descriptionKey: ProductTypesKeys.noCareInstructionsDescription,
              compact: true,
            )
          else
            AppDataTable<ProductTypeCareInstructionLink>(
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
            ),
          context.ui.spacing.gap(AppSpacing.xs),
          const AppText(ProductTypesKeys.careInstructionsReadOnly),
        ],
      ),
    );
  }
}
