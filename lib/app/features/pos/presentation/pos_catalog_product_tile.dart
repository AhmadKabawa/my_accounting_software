import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_catalog_preferences.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';
import 'pos_catalog_variant_dialog.dart';

class PosCatalogProductTile extends StatelessWidget {
  const PosCatalogProductTile({
    super.key,
    required this.controller,
    required this.item,
    required this.view,
    required this.favorite,
    required this.onFavorite,
    required this.onAdded,
  });

  final PosController controller;
  final PosJson item;
  final PosCatalogView view;
  final bool favorite;
  final VoidCallback onFavorite, onAdded;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final title = item['name'].toString();
    final availability = posDecimal(item['available']);
    final image = item['image'];
    final min = item['price_min'], max = item['price_max'];
    final currency = c.basket!.currency;
    final enabled = c.editable && min != null && availability.sign > 0;
    final contents = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppText.raw(
          title,
          type: AppTextType.titleSmall,
          maxLines: 1,
          useEllipsis: true,
        ),
        Row(
          children: [
            const AppText(PosKeys.stock, type: AppTextType.bodySmall),
            SizedBox(width: context.ui.spacing.xs),
            Flexible(
              child: AppText.raw(
                availability.toString(),
                maxLines: 1,
                useEllipsis: true,
                type: AppTextType.bodySmall,
              ),
            ),
          ],
        ),
        if (min == null)
          const AppText(PosKeys.noPrice, type: AppTextType.bodySmall)
        else
          Wrap(
            spacing: context.ui.spacing.xs,
            children: [
              posMoney(c, Money.fromRaw(min, currency)),
              if (max != null && posDecimal(max) != posDecimal(min))
                posMoney(c, Money.fromRaw(max, currency)),
            ],
          ),
      ],
    );
    final favoriteButton = AppIconButton(
      favorite ? AppIcons.star : AppIcons.starOutline,
      tooltipKey: PosKeys.favorites,
      onPressed: onFavorite,
      variant: AppButtonVariant.text,
      size: AppButtonSize.small,
    );
    return AppCard(
      padding: AppSpacing.xs,
      onTap: enabled
          ? () async {
              try {
                final selected = await choosePosCatalogVariant(
                  context,
                  c,
                  item,
                );
                if (selected != null && await c.add(selected)) onAdded();
              } catch (e) {
                c.report(e);
              }
            }
          : null,
      child: view == PosCatalogView.list
          ? Row(
              children: [
                Expanded(child: contents),
                favoriteButton,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (view == PosCatalogView.images)
                  Expanded(
                    child: image is String && image.isNotEmpty
                        ? AppImage.network(
                            image,
                            semanticsLabel: title,
                            fit: BoxFit.cover,
                          )
                        : const AppIcon(AppIcons.image, size: AppIconSize.lg),
                  ),
                contents,
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: favoriteButton,
                ),
              ],
            ),
    );
  }
}
