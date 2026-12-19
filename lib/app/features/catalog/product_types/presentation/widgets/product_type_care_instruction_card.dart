import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/care_type_presentation.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_care_instruction_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';

class ProductTypeCareInstructionCard extends StatelessWidget {
  const ProductTypeCareInstructionCard({
    super.key,
    required this.link,
    required this.canManage,
    required this.processing,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onRequiredChanged,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onRemove,
  });

  final ProductTypeCareInstructionLink link;
  final bool canManage;
  final bool processing;
  final bool canMoveUp;
  final bool canMoveDown;
  final ValueChanged<bool> onRequiredChanged;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.raw(link.careInstruction.name, type: AppTextType.titleSmall),
        Directionality(
          textDirection: TextDirection.ltr,
          child: AppText.raw(
            link.careInstruction.code,
            type: AppTextType.labelSmall,
          ),
        ),
        AppText(careTypeLabel(link.careInstruction.careType)),
        if (canManage)
          AppSwitch(
            value: link.isRequired,
            labelKey: ProductTypesKeys.isRequired,
            onChanged: !processing ? onRequiredChanged : null,
            loading: processing,
          )
        else if (link.isRequired)
          const AppBadge(
            label: ProductTypesKeys.isRequired,
            tone: AppBadgeTone.warning,
            size: AppBadgeSize.small,
          )
        else
          const AppText(ProductTypesKeys.optional),
        AppText(ProductTypesKeys.sortOrder, type: AppTextType.labelSmall),
        AppText.raw(link.sortOrder.toString(), type: AppTextType.bodySmall),
        if (canManage)
          Wrap(
            alignment: WrapAlignment.end,
            children: [
              AppIconButton(
                AppIcons.moveSortUp,
                tooltipKey: ProductTypesKeys.moveCareInstructionUp,
                onPressed: processing || !canMoveUp ? null : onMoveUp,
              ),
              AppIconButton(
                AppIcons.sortDescending,
                tooltipKey: ProductTypesKeys.moveCareInstructionDown,
                onPressed: processing || !canMoveDown ? null : onMoveDown,
              ),
              AppIconButton(
                AppIcons.close,
                tooltipKey: ProductTypesKeys.removeLink,
                onPressed: processing ? null : onRemove,
              ),
            ],
          ),
      ],
    ),
  );
}
