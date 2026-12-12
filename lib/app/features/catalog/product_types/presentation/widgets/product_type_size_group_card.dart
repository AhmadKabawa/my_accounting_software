import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_size_group_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';

class ProductTypeSizeGroupCard extends StatelessWidget {
  const ProductTypeSizeGroupCard({
    super.key,
    required this.link,
    required this.canManage,
    required this.processing,
    required this.onDefaultChanged,
    required this.onRemove,
  });

  final ProductTypeSizeGroupLink link;
  final bool canManage;
  final bool processing;
  final ValueChanged<bool> onDefaultChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.raw(link.sizeGroupName, type: AppTextType.titleSmall),
        Directionality(
          textDirection: TextDirection.ltr,
          child: AppText.raw(link.sizeGroupCode, type: AppTextType.labelSmall),
        ),
        if (link.sizeSystemName != null)
          AppText.raw(link.sizeSystemName!)
        else
          const AppText(CommonKeys.noValue),
        if (link.genderName != null)
          AppText.raw(link.genderName!)
        else
          const AppText(CommonKeys.noValue),
        if (canManage)
          AppSwitch(
            value: link.isDefault,
            labelKey: ProductTypesKeys.isDefault,
            onChanged: !processing ? onDefaultChanged : null,
            loading: processing,
          )
        else if (link.isDefault)
          const AppBadge(
            label: ProductTypesKeys.isDefault,
            tone: AppBadgeTone.neutral,
            size: AppBadgeSize.small,
          )
        else
          const AppText(ProductTypesKeys.notDefault),
        AppText(ProductTypesKeys.sortOrder, type: AppTextType.labelSmall),
        AppText.raw(link.sortOrder.toString(), type: AppTextType.bodySmall),
        if (canManage)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: AppIconButton(
              AppIcons.close,
              tooltipKey: ProductTypesKeys.removeLink,
              onPressed: processing ? null : onRemove,
            ),
          ),
      ],
    ),
  );
}
