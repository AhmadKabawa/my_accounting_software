import '../../domain/portal_common.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:flutter/material.dart';

import '../localization/portal_keys.dart';

class PortalPrice extends StatelessWidget {
  const PortalPrice({
    super.key,
    required this.minimum,
    required this.currency,
    this.maximum,
    this.prominent = false,
  });

  final bool prominent;
  final Money minimum;
  final Money? maximum;
  final CurrencyDisplay currency;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: context.ui.spacing.xs,
    children: [
      if (minimum.currencyId == currency.currencyId)
        AppBatchedMoneyText(
          money: minimum,
          currency: currency,
          keepNative: true,
          textType: prominent ? AppTextType.amountKpi : AppTextType.amountLg,
        ),
      if (maximum != null &&
          maximum != minimum &&
          maximum!.currencyId == currency.currencyId) ...[
        const AppText(PortalKeys.toPrice),
        AppBatchedMoneyText(
          money: maximum!,
          currency: currency,
          keepNative: true,
          textType: prominent ? AppTextType.amountKpi : AppTextType.amountLg,
        ),
      ],
    ],
  );
}

class PortalStockBadge extends StatelessWidget {
  const PortalStockBadge.exact(String count, {super.key})
    : label = PortalKeys.quantity,
      quantity = count;
  const PortalStockBadge.level(this.label, {super.key})
    : assert(
        label == PortalKeys.available ||
            label == PortalKeys.low ||
            label == PortalKeys.out,
      ),
      quantity = null;

  final PortalKeys label;
  final String? quantity;

  @override
  Widget build(BuildContext context) => AppBadge(
    label: label,
    labelArgs: quantity == null ? null : {'count': quantity!},
    icon: AppIcons.stockBalances,
  );
}

class PortalPhoto extends StatelessWidget {
  const PortalPhoto({super.key, required this.name, this.url});

  final String name;
  final String? url;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: AppAspectRatio.bannerImage.of(context),
    child: url == null || url!.isEmpty
        ? const Center(child: AppIcon(AppIcons.image))
        : AppImage.network(url!, semanticsLabel: name, fit: BoxFit.contain),
  );
}

/// Content only. The grid owns the card, activation and keyboard interaction.
class PortalProductCard extends StatelessWidget {
  const PortalProductCard({
    super.key,
    required this.name,
    this.imageUrl,
    this.brand,
    this.price,
    this.stock,
    this.colors = const [],
    this.large = false,
  });

  final String name;
  final String? imageUrl, brand;
  final List<String> colors;
  final PortalPrice? price;
  final PortalStockBadge? stock;
  final bool large;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: context.ui.spacing.xs,
    children: [
      PortalPhoto(name: name, url: imageUrl),
      AppText.raw(
        name,
        type: large ? AppTextType.titleLarge : AppTextType.titleSmall,
      ),
      if (brand?.isNotEmpty == true) AppText.raw(brand!),
      ?price,
      if (colors.isNotEmpty) AppText.raw(colors.join(' · ')),
      ?stock,
    ],
  );
}

PortalStockBadge? portalBadge(PortalStock stock, {required bool customer}) =>
    switch (stock) {
      PortalHiddenStock() => null,
      PortalExactStock(:final quantity) =>
        customer ? null : PortalStockBadge.exact(quantity.toString()),
      PortalLevelStock(:final level) => PortalStockBadge.level(switch (level) {
        PortalStockLevel.available => PortalKeys.available,
        PortalStockLevel.low => PortalKeys.low,
        PortalStockLevel.out => PortalKeys.out,
      }),
    };
