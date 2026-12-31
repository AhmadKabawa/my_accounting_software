import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:flutter/widgets.dart';

import '../../domain/portal_product_models.dart';
import '../localization/portal_keys.dart';
import 'product_card.dart';

PortalPrice? selectionPrice(
  PortalProductDetails product,
  Iterable<PortalVariant> variants,
) {
  final currency = product.currency;
  if (currency == null) return null;
  final prices = <Money>[];
  for (final variant in variants) {
    final price = variant.price;
    if (price == null || price.currencyId != currency.currencyId) return null;
    prices.add(price);
  }
  if (prices.isEmpty) return null;
  prices.sort((a, b) => a.compareTo(b));
  return PortalPrice(
    prominent: true,
    minimum: prices.first,
    maximum: prices.last,
    currency: currency,
  );
}

List<String> productPhotos(PortalProductDetails product, int? color) {
  final images = product.images.where(
    (image) => color == null || image.productColorId == null ||
        image.productColorId == color,
  );
  return <String>{
    if (color != null)
      for (final option in product.colors.where((c) => c.productColorId == color))
        ...option.imageUrls,
    if (color != null)
      for (final image in images.where((i) => i.productColorId == color))
        image.url,
    for (final image in images.where((i) => i.isPrimary)) image.url,
    for (final image in images) image.url,
    if (color == null)
      for (final option in product.colors) ...option.imageUrls,
  }.where((url) => url.trim().isNotEmpty).toList(growable: false);
}

List<AppDetailField> _fields(Map<PortalKeys, String?> values) => [
  for (final entry in values.entries)
    if (entry.value?.trim().isNotEmpty == true)
      AppDetailField(entry.key, AppText.raw(entry.value!)),
];

List<AppDetailField> variantCodes(PortalVariant? variant) => [
  if (variant != null) ...[
    if (variant.sku.isNotEmpty)
      AppDetailField(
        PortalKeys.sku,
        AppText.raw(variant.sku, type: AppTextType.codeMono),
      ),
    if (variant.barcode?.isNotEmpty == true)
      AppDetailField(
        PortalKeys.barcode,
        AppText.raw(variant.barcode!, type: AppTextType.codeMono),
      ),
  ],
];

List<AppDetailField> specifications(PortalProductDetails p) => _fields({
  PortalKeys.sport: p.sports.join(' · '),
  PortalKeys.season: p.seasons.join(' · '),
  PortalKeys.gender: p.genders.join(' · '),
  PortalKeys.age: p.ageGroups.join(' · '),
});

List<AppDetailField> composition(BuildContext context, PortalProductDetails p) {
  final primary = PortalKeys.primary.tr(context: context);
  return _fields({
    PortalKeys.materials: p.materials
        .map((m) => '${m.name} ${m.percentage}%')
        .join(' · '),
    PortalKeys.fabrics: p.fabrics
        .map((f) => [f.name, if (f.isPrimary) primary, ?f.notes].join(' · '))
        .join('\n'),
    PortalKeys.care: p.care
        .map((c) => [c.name, ?c.notes].join(' · '))
        .join('\n'),
  });
}
