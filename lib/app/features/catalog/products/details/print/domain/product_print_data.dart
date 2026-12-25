final class ProductPrintCurrency {
  const ProductPrintCurrency({
    required this.id,
    required this.code,
    required this.symbol,
    required this.decimalPlaces,
  });

  final int id;
  final String code;
  final String? symbol;
  final int decimalPlaces;
}

final class ProductPrintPriceList {
  const ProductPrintPriceList({
    required this.id,
    required this.currencyId,
    required this.code,
    required this.name,
    required this.priceType,
  });

  final int id;
  final int currencyId;
  final String code;
  final String name;
  final String priceType;
}

final class ProductPrintItem {
  const ProductPrintItem(this.json);

  final Map<String, Object?> json;

  int get variantId => _asInt(json['variant_id']) ?? 0;
  bool get isActive => json['is_active'] != false;

  Map<String, Object?> get product => _asMap(json['product']);
  Map<String, Object?> get size => _asMap(json['size']);
  Map<String, Object?> get color => _asMap(json['color']);

  List<Map<String, Object?>> get materials => _asMaps(json['materials']);
  List<Map<String, Object?>> get fabrics => _asMaps(json['fabrics']);
  List<Map<String, Object?>> get care => _asMaps(json['care']);
  List<Map<String, Object?>> get barcodes => _asMaps(json['barcodes']);
  List<Map<String, Object?>> get prices => _asMaps(json['prices']);

  static Map<String, Object?> _asMap(Object? value) =>
      value is Map<String, Object?>
      ? Map<String, Object?>.from(value)
      : const {};

  static List<Map<String, Object?>> _asMaps(Object? value) {
    if (value is! List) return const [];
    return [
      for (final item in value)
        if (item is Map<String, Object?>) Map<String, Object?>.from(item),
    ];
  }

  static int? _asInt(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');
}

final class ProductPrintData {
  const ProductPrintData({
    required this.generatedAt,
    required this.priceAt,
    required this.currencies,
    required this.priceLists,
    required this.missingVariantIds,
    required this.items,
    this.selectedCurrencyIds = const [],
  });

  final DateTime? generatedAt;
  final DateTime? priceAt;
  final List<ProductPrintCurrency> currencies;
  final List<ProductPrintPriceList> priceLists;
  final List<int> missingVariantIds;
  final List<ProductPrintItem> items;
  final List<int> selectedCurrencyIds;

  factory ProductPrintData.fromJson(Map<String, Object?> json) {
    final currencies = <ProductPrintCurrency>[];
    final rawCurrencies = json['currencies'];
    if (rawCurrencies is List) {
      for (final raw in rawCurrencies) {
        if (raw is! Map<String, Object?>) continue;
        final row = Map<String, Object?>.from(raw);
        final id = _asInt(row['id']);
        if (id == null) continue;
        currencies.add(
          ProductPrintCurrency(
            id: id,
            code: row['code']?.toString() ?? '',
            symbol: row['symbol']?.toString(),
            decimalPlaces: _asInt(row['decimal_places']) ?? 2,
          ),
        );
      }
    }

    final lists = <ProductPrintPriceList>[];
    final rawLists = json['price_lists'];
    if (rawLists is List) {
      for (final raw in rawLists) {
        if (raw is! Map) continue;
        final row = Map<String, Object?>.from(raw);
        final id = _asInt(row['id']);
        final currencyId = _asInt(row['currency_id']);
        if (id == null || currencyId == null) continue;
        lists.add(
          ProductPrintPriceList(
            id: id,
            currencyId: currencyId,
            code: row['code']?.toString() ?? '',
            name: row['name']?.toString() ?? '',
            priceType: row['price_type']?.toString() ?? '',
          ),
        );
      }
    }

    final items = <ProductPrintItem>[];
    final rawItems = json['items'];
    if (rawItems is List) {
      for (final raw in rawItems) {
        if (raw is Map<String, Object?>) {
          final item = ProductPrintItem(Map<String, Object?>.from(raw));
          if (item.variantId > 0) items.add(item);
        }
      }
    }

    final missing = <int>[];
    final rawMissing = json['missing_variant_ids'];
    if (rawMissing is List) {
      for (final value in rawMissing) {
        final id = _asInt(value);
        if (id != null && id > 0) missing.add(id);
      }
    }

    return ProductPrintData(
      generatedAt: DateTime.tryParse(json['generated_at']?.toString() ?? ''),
      priceAt: DateTime.tryParse(json['price_at']?.toString() ?? ''),
      currencies: List.unmodifiable(currencies),
      priceLists: List.unmodifiable(lists),
      missingVariantIds: List.unmodifiable(missing),
      items: List.unmodifiable(items),
      selectedCurrencyIds: List.unmodifiable([
        for (final value in (json['selected_currency_ids'] as List? ?? const []))
          if (_asInt(value) case final int id) id,
      ]),
    );
  }

  static int? _asInt(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');
}
