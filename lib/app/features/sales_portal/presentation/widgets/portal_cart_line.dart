import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';

import '../../domain/portal_cart_models.dart';
import '../cart/portal_cart_cubit.dart';
import '../localization/portal_cart_keys.dart';
import 'product_card.dart';

class PortalLineCard extends StatelessWidget {
  const PortalLineCard({super.key, required this.cart, required this.line});
  final PortalCartCubit cart;
  final PortalCartLine line;
  @override
  Widget build(BuildContext context) {
    final s = cart.state;
    final price = line.seenUnitPrice;
    final currency = s.currency;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          Row(
            spacing: context.ui.spacing.sm,
            children: [
              SizedBox(
                width: AppFieldWidth.extraSmall.of(context),
                child: PortalPhoto(name: line.productName, url: line.imageUrl),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText.raw(line.productName, type: AppTextType.titleSmall),
                    AppText.raw(
                      [
                        line.sku,
                        line.color,
                        line.size,
                      ].whereType<String>().join(' · '),
                    ),
                    if (price != null &&
                        currency != null &&
                        price.currencyId == currency.currencyId)
                      AppBatchedMoneyText.resolved(
                        money: price,
                        currency: currency,
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (line.note case final note?) AppText.raw(note),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: context.ui.spacing.xs,
            children: [
              if (s.editable)
                AppIconButton(
                  AppIcons.remove,
                  tooltipKey: PortalCartKeys.less,
                  onPressed: line.quantity <= Decimal.one
                      ? null
                      : () => cart.adjust(line, increase: false),
                ),
              AppText.raw(
                line.quantity.toString(),
                type: AppTextType.titleMedium,
              ),
              if (s.editable) ...[
                AppIconButton(
                  AppIcons.add,
                  tooltipKey: PortalCartKeys.more,
                  onPressed: line.quantity >= PortalCartCubit.maxQuantity
                      ? null
                      : () => cart.adjust(line, increase: true),
                ),
                AppIconButton(
                  AppIcons.delete,
                  tooltipKey: PortalCartKeys.remove,
                  onPressed: () async {
                    if (await showConfirmDialog(
                          context,
                          titleKey: PortalCartKeys.remove,
                          messageKey: PortalCartKeys.removePrompt,
                        ) &&
                        context.mounted)
                      cart.remove(line);
                  },
                ),
              ],
              for (final warning in s.warnings)
                if (warning.variantId == line.variantId)
                  AppBadge(
                    label: warning.type == PortalWarningType.unavailable
                        ? PortalCartKeys.unavailable
                        : PortalCartKeys.insufficient,
                    tone: AppBadgeTone.warning,
                  ),
            ],
          ),
        ],
      ),
    );
  }
}
