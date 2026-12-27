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
    return Padding(
      padding: EdgeInsets.only(bottom: context.ui.spacing.xs),
      child: AppCard(
        onTap: !c.editable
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
        child: Row(
          children: [
            if (item.json['image_url'] case final String url)
              SizedBox(
                width: AppComponentSize.large.of(context),
                height: AppComponentSize.large.of(context),
                child: AppImage.network(
                  url,
                  fit: BoxFit.cover,
                  semanticsLabel:
                      (item.title ??
                      PosKeys.unknownProduct.tr(context: context)),
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText.raw(
                    (item.title ??
                        PosKeys.unknownProduct.tr(context: context)),
                    type: AppTextType.titleMedium,
                    maxLines: 2,
                  ),
                  AppText.raw(item.details, maxLines: 2),
                  Row(
                    children: [
                      const AppText(PosKeys.stock),
                      AppText.raw(' ${item.available}'),
                    ],
                  ),
                  if (item.available.sign <= 0 &&
                      c.can('inventory.view_other_branches'))
                    AppButton(
                      PosKeys.otherBranches,
                      onPressed: () =>
                          showOtherBranches(context, c, item),
                      variant: AppButtonVariant.text,
                    ),
                ],
              ),
            ),
            if (item.price case final price?)
              posMoney(c, price)
            else
              const AppText(PosKeys.noPrice),
          ],
        ),
      ),
    );
  }
}
