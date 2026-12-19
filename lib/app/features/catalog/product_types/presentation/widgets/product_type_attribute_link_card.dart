import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_attribute_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';

class ProductTypeAttributeLinkCard extends StatelessWidget {
  const ProductTypeAttributeLinkCard({
    super.key,
    required this.link,
    required this.dataTypeBadge,
    required this.requiredControl,
    required this.canManage,
    required this.busy,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onRemove,
  });

  final ProductTypeAttributeLink link;
  final Widget dataTypeBadge;
  final Widget requiredControl;
  final bool canManage;
  final bool busy;
  final bool canMoveUp;
  final bool canMoveDown;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText.raw(link.name, type: AppTextType.titleSmall),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: AppText.raw(link.code, type: AppTextType.labelSmall),
                  ),
                ],
              ),
            ),
            dataTypeBadge,
          ],
        ),
        context.ui.spacing.gap(AppSpacing.sm),
        requiredControl,
        if (canManage)
          Wrap(
            alignment: WrapAlignment.end,
            spacing: context.ui.spacing.xs,
            children: [
              AppIconButton(
                AppIcons.moveSortUp,
                tooltipKey: ProductTypesKeys.moveAttributeUp,
                onPressed: busy || !canMoveUp ? null : onMoveUp,
              ),
              AppIconButton(
                AppIcons.sortDescending,
                tooltipKey: ProductTypesKeys.moveAttributeDown,
                onPressed: busy || !canMoveDown ? null : onMoveDown,
              ),
              AppIconButton(
                AppIcons.close,
                tooltipKey: ProductTypesKeys.removeLink,
                onPressed: busy ? null : onRemove,
              ),
            ],
          ),
      ],
    ),
  );
}
