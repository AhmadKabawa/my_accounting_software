import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/helper/responsive_helper.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';
import 'pos_variant_matrix.dart';

class PosCatalogProductTile extends StatelessWidget {
  const PosCatalogProductTile({
    super.key,
    required this.controller,
    required this.item,
    required this.onAdded,
  });

  final PosController controller;
  final PosVariant item;
  final VoidCallback onAdded;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final colors = Theme.of(context).colorScheme;
    final title = item.title ?? PosKeys.unknownProduct.tr(context: context);
    final price = item.price;
    final outOfStock = item.available.sign <= 0;
    final imageUrl = item.json['image_url'] is String
        ? item.json['image_url'] as String
        : null;
    final thumbHeight = AppComponentSize.large.of(context);
    return AppCard(
      padding: AppSpacing.sm,
      onTap: !c.editable || price == null
          ? null
          : () async {
              try {
                final chosen = await showPosMatrix(context, c, item);
                if (chosen != null) {
                  await c.add(chosen);
                  onAdded();
                }
              } catch (e) {
                c.report(e);
              }
            },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: Rh.circularRadius(context, AppRadius.sm),
            child: Container(
              height: thumbHeight,
              color: colors.surfaceContainerHighest,
              alignment: Alignment.center,
              child: imageUrl != null
                  ? AppImage.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: thumbHeight,
                      semanticsLabel: title,
                    )
                  : AppIcon(
                      AppIcons.image,
                      size: AppIconSize.lg,
                      color: colors.onSurfaceVariant,
                    ),
            ),
          ),
          context.ui.spacing.gap(AppSpacing.xs),
          AppText.raw(
            title,
            type: AppTextType.titleSmall,
            maxLines: 2,
            useEllipsis: true,
          ),
          if (item.details.isNotEmpty)
            AppText.raw(
              item.details,
              type: AppTextType.bodySmall,
              color: colors.onSurfaceVariant,
              maxLines: 1,
              useEllipsis: true,
            ),
          const Spacer(),
          Row(
            children: [
              AppIcon(
                outOfStock ? AppIcons.warning : AppIcons.check,
                size: AppIconSize.sm,
                tone: outOfStock ? AppIconTone.danger : AppIconTone.success,
              ),
              SizedBox(width: context.ui.spacing.xs),
              Flexible(
                child: AppText.raw(
                  item.available.toString(),
                  type: AppTextType.bodySmall,
                  color: outOfStock ? colors.error : colors.onSurface,
                  maxLines: 1,
                  useEllipsis: true,
                ),
              ),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: price != null
                ? posMoney(c, price)
                : const AppBadge(
                    label: PosKeys.noPrice,
                    tone: AppBadgeTone.warning,
                    size: AppBadgeSize.small,
                  ),
          ),
          if (outOfStock && c.can('inventory.view_other_branches'))
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(
                PosKeys.otherBranches,
                icon: AppIcons.warehouses,
                onPressed: () => showOtherBranches(context, c, item),
                variant: AppButtonVariant.text,
                size: AppButtonSize.small,
              ),
            ),
        ],
      ),
    );
  }
}
