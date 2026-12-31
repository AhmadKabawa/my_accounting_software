import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';

import 'portal_common.dart';

final class PortalImage {
  const PortalImage({
    required this.url,
    required this.isPrimary,
    this.alt,
    this.productColorId,
  });
  final String url;
  final bool isPrimary;
  final String? alt;
  final int? productColorId;
}

final class PortalSize {
  const PortalSize({
    required this.sizeId,
    required this.name,
    required this.sortOrder,
  });
  final int sizeId, sortOrder;
  final String name;
}

final class PortalVariant {
  const PortalVariant({
    required this.variantId,
    required this.sku,
    required this.stock,
    required this.selectable,
    this.productColorId,
    this.sizeId,
    this.barcode,
    this.price,
  });
  final int variantId;
  final String sku;
  final int? productColorId, sizeId;
  final String? barcode;
  final Money? price;
  final PortalStock stock;
  final bool selectable;
}

typedef PortalMaterial = ({String name, String percentage});
typedef PortalFabric = ({
  int fabricTypeId,
  String name,
  bool isPrimary,
  String? notes,
});
typedef PortalCare = ({String name, String? icon, String? notes});

final class PortalProductDetails {
  final CurrencyDisplay? currency;
  const PortalProductDetails({
    this.currency,
    required this.id,
    required this.name,
    required this.seasons,
    required this.sports,
    required this.genders,
    required this.ageGroups,
    required this.images,
    required this.colors,
    required this.sizes,
    required this.variants,
    required this.materials,
    required this.fabrics,
    required this.care,
    required this.otherBranchesEnabled,
    this.brand,
    this.category,
    this.modelCode,
    this.description,
    this.priceListId,
  });
  final int id;
  final String name;
  final PortalRef? brand, category;
  final String? modelCode, description;
  final List<String> seasons, sports, genders, ageGroups;
  final List<PortalImage> images;
  final List<PortalColor> colors;
  final List<PortalSize> sizes;
  final List<PortalVariant> variants;
  final List<PortalMaterial> materials;
  final List<PortalFabric> fabrics;
  final List<PortalCare> care;
  final int? priceListId;
  final bool otherBranchesEnabled;
}

final class PortalScanResult {
  const PortalScanResult({
    required this.found,
    required this.barcode,
    this.productId,
    this.variantId,
    this.productColorId,
    this.sizeId,
  });
  final bool found;
  final String barcode;
  final int? productId, variantId, productColorId, sizeId;
}

typedef PortalBranchStockRow = ({
  int branchId,
  String branchName,
  PortalStock stock,
});
