import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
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
    final title =
        item.title ?? PosKeys.unknownProduct.tr(context: context);
    final price = item.price;
    return AppCard(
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
          if (item.json['image_url'] case final String url)
            Center(
              child: SizedBox(
                width: AppComponentSize.large.of(context),
                height: AppComponentSize.large.of(context),
                child: AppImage.network(
                  url,
                  fit: BoxFit.cover,
                  semanticsLabel: title,
                ),
              ),
            ),
          AppText.raw(
            title,
            type: AppTextType.titleMedium,
            maxLines: 2,
          ),
          AppText.raw(item.details, maxLines: 2),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const AppText(PosKeys.stock),
                  SizedBox(width: context.ui.spacing.xs),
                  Expanded(child: AppText.raw(item.available.toString(), maxLines: 1)),
                ],
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: price != null
                    ? posMoney(c, price)
                    : const AppText(PosKeys.noPrice),
              ),
            ],
          ),
          if (item.available.sign <= 0 &&
              c.can('inventory.view_other_branches'))
            AppButton(
              PosKeys.otherBranches,
              onPressed: () => showOtherBranches(context, c, item),
              variant: AppButtonVariant.text,
              size: AppButtonSize.small,
            ),
        ],
      ),
    );
  }
}
