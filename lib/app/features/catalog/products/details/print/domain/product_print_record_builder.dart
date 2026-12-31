import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

import 'package:accounting_software/app/core/foundation/config/app_config.dart';

import 'product_print_data.dart';
import 'product_print_selection.dart';

final class ProductPrintBuildOptions {
  const ProductPrintBuildOptions({
    required this.selection,
    required this.currencies,
    required this.priceLists,
  });

  final ProductPrintSelection selection;
  final List<ProductPrintCurrency> currencies;
  final List<ProductPrintPriceList> priceLists;
}

final class ProductPrintBuildResult {
  const ProductPrintBuildResult({
    required this.record,
    required this.priceStatus,
  });

  final PrintRecord record;
  final String priceStatus;
}

abstract final class ProductPrintRecordBuilder {
  static ProductPrintBuildResult build(
    ProductPrintItem item,
    ProductPrintBuildOptions options,
  ) {
    final selection = options.selection;
    final values = <String, PrintValue>{};
    final product = item.product;
    final size = item.size;
    final color = item.color;
    final brand = _map(product['brand']);
    final origin = _map(product['origin_country']);

    _putText(values, 'sku', item.json['sku']);
    _putText(
      values,
      'productName',
      product['name'] ?? item.json['variant_name'],
    );
    _putText(values, 'brand', brand['name']);
    if (PrintImageReference.fromBrandLogo(
          brand['logo']?.toString(),
          projectUrl: AppConfig.baseUrl,
        )
        case final logo?) {
      values[printBrandLogoFieldId] = PrintImageValue(logo);
    }
    _putText(values, 'modelCode', product['model_code']);
    _putText(values, 'description', product['description']);
    _putText(values, 'origin', origin['name']);

    final sizeValue = selection.sizeMode == ProductPrintSizeMode.code
        ? size['code']
        : size['name'];
    _putText(values, 'size', sizeValue);

    if (selection.colorMode == ProductPrintColorMode.name) {
      _putText(values, 'color', color['name']);
    } else {
      final parts = _colorParts(color, selection.colorMode);
      if (parts.isNotEmpty) {
        values['colorParts'] = PrintListValue(parts);
        values['color'] = PrintTextValue(parts.join(' · '));
      } else {
        _putText(values, 'color', color['name']);
      }
    }

    final materials = _components(
      item.materials,
      selection.materialMode,
      'percentage',
    );
    if (materials.isNotEmpty) {
      values['materials'] = PrintListValue(materials);
    }
    final fabrics = _components(
      item.fabrics,
      selection.materialMode,
      'percentage',
    );
    if (fabrics.isNotEmpty) values['fabrics'] = PrintListValue(fabrics);

    final care = [
      for (final row in item.care)
        _firstText(row, const ['name', 'notes', 'code']),
    ].where((value) => value.isNotEmpty).toList(growable: false);
    if (care.isNotEmpty) values['care'] = PrintListValue(care);

    final barcode = _firstValidBarcode(item.barcodes);
    if (barcode != null) values['barcode'] = PrintBarcodeValue(barcode);

    ProductPrintSelection single(int list) => ProductPrintSelection(
      priceListIds: [list], currencyIds: selection.currencyIds,
    );
    final previous = selection.previousListId;
    final priceResult = _prices(
      item, options.currencies, options.priceLists,
      selection.comparing
          ? single(selection.priceListIds.firstWhere((id) => id != previous))
          : selection,
    );
    final current = priceResult.price;
    if (selection.comparing && previous != null && current != null &&
        !current.approximate && !current.value.isNegative) {
      final old = _prices(item, options.currencies, options.priceLists, single(previous)).price;
      if (old != null && !old.approximate && old.value > current.value &&
          old.format() != current.format()) {
        values['previousPrice'] = PrintMoneyValue(old.value, old.display, strikeThrough: true);
      }
    }
    if (priceResult.price != null) values['price'] = priceResult.price!;
    if (priceResult.all.isNotEmpty) {
      values['priceAll'] = PrintListValue(priceResult.all);
    }

    return ProductPrintBuildResult(
      record: PrintRecord(values),
      priceStatus: priceResult.status,
    );
  }

  static ({PrintMoneyValue? price, List<String> all, String status}) _prices(
    ProductPrintItem item,
    List<ProductPrintCurrency> currencies,
    List<ProductPrintPriceList> priceLists,
    ProductPrintSelection selection,
  ) {
    if (selection.priceListIds.isEmpty || selection.currencyIds.isEmpty) {
      return (price: null, all: const [], status: 'unavailable');
    }

    final selectedCurrencies = selection.currencyIds.toSet();
    final formatted = <String>[];
    PrintMoneyValue? firstPrice;
    var hasMissingPrice = false;
    var hasRateMissing = false;

    for (final selectedListId in selection.priceListIds) {
      Map<String, Object?>? priceRow;
      for (final row in item.prices) {
        if (_asInt(row['price_list_id']) == selectedListId) {
          priceRow = row;
          break;
        }
      }
      if (priceRow == null) {
        hasMissingPrice = true;
        continue;
      }

      final status = priceRow['status']?.toString() ?? 'unavailable';
      if (status != 'ok') {
        if (status == 'rate_missing') hasRateMissing = true;
        if (status == 'missing') hasMissingPrice = true;
        continue;
      }

      final rawValues = priceRow['values'];
      if (rawValues is! List || rawValues.isEmpty) {
        hasMissingPrice = true;
        continue;
      }
      final list = _priceList(priceLists, selectedListId);
      for (final raw in rawValues) {
        if (raw is! Map<String, Object?>) continue;
        final row = Map<String, Object?>.from(raw);
        final currencyId = _asInt(row['currency_id']);
        if (currencyId == null || !selectedCurrencies.contains(currencyId)) {
          continue;
        }
        final valueStatus = row['status']?.toString();
        if (valueStatus == 'rate_missing') {
          hasRateMissing = true;
          continue;
        }
        if (valueStatus == 'missing') {
          hasMissingPrice = true;
          continue;
        }
        if (valueStatus == 'unavailable') continue;
        final amount = row['amount'];
        final currency = _currency(currencies, currencyId);
        if (amount == null || amount is String && amount.trim().isEmpty) {
          hasMissingPrice = true;
          continue;
        }
        if (currency == null) continue;
        final money = Money.fromRaw(amount, currencyId);
        final display = CurrencyDisplay(
          currencyId: currencyId,
          decimalPlaces: currency.decimalPlaces,
          label: currency.symbol?.isNotEmpty == true
              ? currency.symbol
              : currency.code,
        );
        final value = PrintMoneyValue(
          money,
          display,
          approximate: row['approximate'] == true,
          rateAt: [
            if (row['source_rate_at'] != null) row['source_rate_at'].toString(),
            if (row['target_rate_at'] != null && row['target_rate_at'] != row['source_rate_at'])
              row['target_rate_at'].toString(),
          ].join(' / '),
        );
        firstPrice ??= value;
        final formattedValue = value.format();
        final listName = list?.name.trim() ?? '';
        final listCode = list?.code.trim() ?? '';
        final listLabel = listName.isNotEmpty
            ? listName
            : listCode.isNotEmpty
            ? listCode
            : 'List $selectedListId';
        formatted.add(
          selection.priceListIds.length == 1
              ? formattedValue
              : '$listLabel: $formattedValue',
        );
      }
    }

    return (
      price: firstPrice,
      all: List.unmodifiable(formatted),
      status: firstPrice != null
          ? 'ok'
          : hasRateMissing
          ? 'rate_missing'
          : hasMissingPrice
          ? 'missing'
          : 'unavailable',
    );
  }

  static ProductPrintPriceList? _priceList(
    List<ProductPrintPriceList> priceLists,
    int id,
  ) {
    for (final priceList in priceLists) {
      if (priceList.id == id) return priceList;
    }
    return null;
  }

  static ProductPrintCurrency? _currency(
    List<ProductPrintCurrency> currencies,
    int id,
  ) {
    for (final currency in currencies) {
      if (currency.id == id) return currency;
    }
    return null;
  }

  static List<String> _colorParts(
    Map<String, Object?> color,
    ProductPrintColorMode mode,
  ) {
    final raw = color['components'];
    if (raw is! List) return const [];
    final result = <String>[];
    for (final value in raw) {
      if (value is! Map<String, Object?>) continue;
      final row = Map<String, Object?>.from(value);
      final name = row['name']?.toString() ?? '';
      final part = row['part_name']?.toString() ?? '';
      final label = name.isEmpty
          ? part
          : part.isEmpty
          ? name
          : '$part: $name';
      if (label.trim().isEmpty) continue;
      final percentage = row['percentage']?.toString();
      final showPercent = mode == ProductPrintColorMode.partsWithPercentages;
      result.add(
        showPercent && percentage != null ? '$label ($percentage%)' : label,
      );
    }
    return List.unmodifiable(result);
  }

  static List<String> _components(
    List<Map<String, Object?>> rows,
    ProductPrintComponentMode mode,
    String percentageKey,
  ) {
    final result = <String>[];
    for (final row in rows) {
      final name = _firstText(row, const ['name', 'code']);
      if (name.isEmpty) continue;
      final percentage = row[percentageKey]?.toString();
      result.add(
        mode == ProductPrintComponentMode.namesWithPercentages &&
                percentage != null
            ? '$name ($percentage%)'
            : name,
      );
    }
    return List.unmodifiable(result);
  }

  static String? _firstValidBarcode(List<Map<String, Object?>> rows) {
    for (final primary in [true, false]) {
      for (final row in rows) {
        if (row['is_active'] == false || row['is_primary'] != primary) {
          continue;
        }
        final value = row['barcode']?.toString().trim() ?? '';
        final type = row['barcode_type']?.toString() ?? '';
        final symbology = BarcodeSymbology.tryParse(type);
        if (symbology != null && symbology.isValid(value)) return value;
      }
    }
    return null;
  }

  static Map<String, Object?> _map(Object? value) =>
      value is Map<String, Object?>
      ? Map<String, Object?>.from(value)
      : const {};

  static void _putText(
    Map<String, PrintValue> values,
    String key,
    Object? raw,
  ) {
    final value = raw?.toString().trim() ?? '';
    if (value.isNotEmpty) values[key] = PrintTextValue(value);
  }

  static String _firstText(Map<String, Object?> row, List<String> keys) {
    for (final key in keys) {
      final value = row[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
    return '';
  }

  static int? _asInt(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');
}
