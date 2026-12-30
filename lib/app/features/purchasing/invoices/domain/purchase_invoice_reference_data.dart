import 'package:equatable/equatable.dart';

import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';

class PurchaseSupplierOption extends Equatable {
  const PurchaseSupplierOption({
    required this.id,
    required this.partyId,
    required this.name,
    required this.defaultCurrencyId,
    required this.paymentTermsDays,
  });

  final int id;
  final int partyId;
  final String name;
  final int? defaultCurrencyId;
  final int? paymentTermsDays;

  @override
  List<Object?> get props => [
    id,
    partyId,
    name,
    defaultCurrencyId,
    paymentTermsDays,
  ];
}

class PurchaseProductOption extends Equatable {
  const PurchaseProductOption({
    required this.id,
    required this.name,
    this.modelCode,
    this.brandId,
    this.productTypeId,
    this.imageUrl,
  });

  final int id;
  final String name;
  final String? modelCode;
  final int? brandId;
  final int? productTypeId;
  final String? imageUrl;

  @override
  List<Object?> get props => [id, name, modelCode, brandId, productTypeId, imageUrl];
}

class PurchaseVariantOption extends Equatable {
  const PurchaseVariantOption({
    required this.id,
    required this.productId,
    required this.sku,
    this.name,
    this.colorId,
    this.colorName,
    this.sizeId,
    this.sizeName,
  });

  final int id;
  final int productId;
  final String sku;
  final String? name;
  final int? colorId;
  final String? colorName;
  final int? sizeId;
  final String? sizeName;

  @override
  List<Object?> get props => [
    id,
    productId,
    sku,
    name,
    colorId,
    colorName,
    sizeId,
    sizeName,
  ];
}

class PurchaseCurrencyOption extends Equatable {
  const PurchaseCurrencyOption({
    required this.id,
    required this.code,
    required this.name,
    required this.isBase,
    required this.rounding,
    this.symbol,
  });

  final int id;
  final String code;
  final String name;
  final bool isBase;
  final MoneyRounding rounding;
  final String? symbol;

  @override
  List<Object?> get props => [id, code, name, isBase, rounding, symbol];
}

class PurchaseWarehouseOption extends Equatable {
  const PurchaseWarehouseOption({
    required this.id,
    required this.code,
    required this.name,
    required this.type,
    this.branchId,
  });

  final int id;
  final String code;
  final String name;
  final String type;
  final int? branchId;

  @override
  List<Object?> get props => [id, code, name, type, branchId];
}

class PurchaseAccountOption extends Equatable {
  const PurchaseAccountOption({
    required this.id,
    required this.name,
    required this.currencyId,
    required this.type,
    this.branchId,
    this.glAccountId,
  });

  final int id;
  final String name;
  final int currencyId;
  final String type;
  final int? branchId;
  final int? glAccountId;

  @override
  List<Object?> get props => [
    id,
    name,
    currencyId,
    type,
    branchId,
    glAccountId,
  ];
}

class PurchaseFilterOption extends Equatable {
  const PurchaseFilterOption(this.id, this.name);

  final int id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

typedef PurchaseProductFilters = ({
  List<PurchaseFilterOption> brands,
  List<PurchaseFilterOption> types,
});
