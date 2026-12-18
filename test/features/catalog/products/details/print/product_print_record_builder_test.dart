import 'dart:convert';
import 'dart:io';

import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_fields.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_record_builder.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_selection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ProductPrintData data;
  late ProductPrintItem item;

  setUp(() {
    final json = jsonDecode(
      File('test/fixtures/product_print_data.json').readAsStringSync(),
    ) as Map<String, Object?>;
    data = ProductPrintData.fromJson(json);
    item = data.items.single;
  });

  test('parser tolerates missing optional response keys', () {
    final parsed = ProductPrintData.fromJson(const <String, Object?>{});
    expect(parsed.items, isEmpty);
    expect(parsed.currencies, isEmpty);
    expect(parsed.priceLists, isEmpty);
    expect(parsed.missingVariantIds, isEmpty);
  });

  test(
    'built-in field identifiers are registered with correct requirements',
    () {
      final ids = ProductPrintFields.registry.definitions
          .map((definition) => definition.id)
          .toSet();
      expect(
        ids,
        containsAll([
          'sku',
          'barcode',
          'productName',
          'price',
          'brand',
          'modelCode',
          'size',
          'color',
          'colorParts',
          'materials',
          'fabrics',
          'care',
          'origin',
          'description',
          'priceAll',
        ]),
      );
      expect(ProductPrintFields.registry['barcode']?.required, isTrue);
      expect(ProductPrintFields.registry['price']?.required, isTrue);
    },
  );

  test('builder applies color, component, size and currency selection', () {
    final result = ProductPrintRecordBuilder.build(
      item,
      ProductPrintBuildOptions(
        currencies: data.currencies,
        priceLists: data.priceLists,
        selection: ProductPrintSelection(
          priceListIds: [20],
          currencyIds: [1, 2],
          colorMode: ProductPrintColorMode.partsWithPercentages,
          materialMode: ProductPrintComponentMode.namesWithPercentages,
          sizeMode: ProductPrintSizeMode.code,
        ),
      ),
    );
    final record = result.record;
    expect((record['size'] as PrintTextValue).value, 'L');
    expect((record['colorParts'] as PrintListValue).values, [
      'Body: Navy (70%)',
      'Trim: White (30%)',
    ]);
    expect((record['materials'] as PrintListValue).values, [
      'Cotton (80%)',
      'Polyester (20%)',
    ]);
    expect((record['barcode'] as PrintBarcodeValue).value, '654321');
    final price = record['price'] as PrintMoneyValue;
    expect(price.approximate, isFalse);
    final all = (record['priceAll'] as PrintListValue).values;
    expect(all, hasLength(2));
    expect(all.last, startsWith('≈ '));
    expect(result.priceStatus, 'ok');
  });

  test('builder includes every selected price list and selected currency', () {
    final multiList = ProductPrintData.fromJson({
      'currencies': [
        {'id': 1, 'code': 'EUR', 'symbol': '€', 'decimal_places': 2},
        {'id': 2, 'code': 'USD', 'symbol': 'USD', 'decimal_places': 2},
      ],
      'price_lists': [
        {'id': 20, 'name': 'Retail', 'code': 'RETAIL', 'currency_id': 1},
        {'id': 21, 'name': 'Wholesale', 'code': 'WHOLESALE', 'currency_id': 1},
      ],
      'items': [
        {
          ...item.json,
          'prices': [
            {
              'price_list_id': 20,
              'status': 'ok',
              'values': [
                {'currency_id': 1, 'amount': '10.00', 'approximate': false},
                {'currency_id': 2, 'amount': '10.80', 'approximate': true},
              ],
            },
            {
              'price_list_id': 21,
              'status': 'ok',
              'values': [
                {'currency_id': 1, 'amount': '8.00', 'approximate': false},
                {'currency_id': 2, 'amount': '8.64', 'approximate': true},
              ],
            },
          ],
        },
      ],
    });
    final result = ProductPrintRecordBuilder.build(
      multiList.items.single,
      ProductPrintBuildOptions(
        currencies: multiList.currencies,
        priceLists: multiList.priceLists,
        selection: ProductPrintSelection(
          priceListIds: [20, 21],
          currencyIds: [1, 2],
        ),
      ),
    );

    final all = (result.record['priceAll'] as PrintListValue).values;
    expect(all, hasLength(4));
    expect(all[0], startsWith('Retail: '));
    expect(all[1], startsWith('Retail: ≈ '));
    expect(all[2], startsWith('Wholesale: '));
    expect(all[3], startsWith('Wholesale: ≈ '));
    expect((result.record['price'] as PrintMoneyValue).approximate, isFalse);
    expect(result.priceStatus, 'ok');
  });

  test('RPC-filtered barcodes are valid without an is_active property', () {
    final barcodeData = ProductPrintData.fromJson({
      'items': [
        {
          ...item.json,
          'barcodes': [
            {
              'barcode': 'ABC123',
              'barcode_type': 'CODE128',
              'is_primary': true,
              'source': 'factory',
            },
          ],
        },
      ],
    });
    final record = ProductPrintRecordBuilder.build(
      barcodeData.items.single,
      ProductPrintBuildOptions(
        currencies: barcodeData.currencies,
        priceLists: barcodeData.priceLists,
        selection: ProductPrintSelection(),
      ),
    ).record;
    expect((record['barcode'] as PrintBarcodeValue).value, 'ABC123');
  });

  test('name modes keep color and size labels without optional parts', () {
    final record = ProductPrintRecordBuilder.build(
      item,
      ProductPrintBuildOptions(
        currencies: data.currencies,
        priceLists: data.priceLists,
        selection: ProductPrintSelection(
          colorMode: ProductPrintColorMode.name,
          sizeMode: ProductPrintSizeMode.name,
        ),
      ),
    ).record;
    expect((record['color'] as PrintTextValue).value, 'Blue');
    expect((record['size'] as PrintTextValue).value, 'Large');
    expect(record['colorParts'], isNull);
  });

  test('rate-missing values are not exposed as prices', () {
    final rateMissing = ProductPrintData.fromJson({
      'currencies': [
        {'id': 1, 'code': 'EUR', 'decimal_places': 2},
      ],
      'items': [
        {
          ...item.json,
          'prices': [
            {
              'price_list_id': 20,
              'status': 'ok',
              'values': [
                {
                  'currency_id': 1,
                  'amount': null,
                  'approximate': false,
                  'status': 'rate_missing',
                },
              ],
            },
          ],
        },
      ],
    });
    final result = ProductPrintRecordBuilder.build(
      rateMissing.items.single,
      ProductPrintBuildOptions(
        currencies: rateMissing.currencies,
        priceLists: rateMissing.priceLists,
        selection: ProductPrintSelection(
          priceListIds: [20],
          currencyIds: [1],
        ),
      ),
    );
    expect(result.record['price'], isNull);
    expect(result.priceStatus, 'rate_missing');
  });

  test('a missing selected price list does not create a price value', () {
    final result = ProductPrintRecordBuilder.build(
      item,
      ProductPrintBuildOptions(
        currencies: data.currencies,
        priceLists: data.priceLists,
        selection: ProductPrintSelection(
          priceListIds: [999],
          currencyIds: [1],
        ),
      ),
    );
    expect(result.record['price'], isNull);
    expect(result.priceStatus, 'missing');
  });

  test('unavailable prices do not create price values', () {
    final unavailable = ProductPrintData.fromJson({
      'currencies': [
        {'id': 1, 'code': 'EUR', 'decimal_places': 2},
      ],
      'items': [
        {
          ...item.json,
          'prices': [
            {'price_list_id': 20, 'status': 'unavailable', 'values': []},
          ],
        },
      ],
    });
    final result = ProductPrintRecordBuilder.build(
      unavailable.items.single,
      ProductPrintBuildOptions(
        currencies: unavailable.currencies,
        priceLists: unavailable.priceLists,
        selection: ProductPrintSelection(
          priceListIds: [20],
          currencyIds: [1],
        ),
      ),
    );
    expect(result.record['price'], isNull);
    expect(result.priceStatus, 'unavailable');
  });
}
, 'decimal_places': 2},
      ],
      'price_lists': [
        {'id': 20, 'name': 'Retail', 'code': 'RETAIL', 'currency_id': 1},
        {'id': 21, 'name': 'Wholesale', 'code': 'WHOLESALE', 'currency_id': 1},
      ],
      'items': [
        {
          ...item.json,
          'prices': [
            {
              'price_list_id': 20,
              'status': 'ok',
              'values': [
                {'currency_id': 1, 'amount': '10.00', 'approximate': false},
                {'currency_id': 2, 'amount': '10.80', 'approximate': true},
              ],
            },
            {
              'price_list_id': 21,
              'status': 'ok',
              'values': [
                {'currency_id': 1, 'amount': '8.00', 'approximate': false},
                {'currency_id': 2, 'amount': '8.64', 'approximate': true},
              ],
            },
          ],
        },
      ],
    });
    final result = ProductPrintRecordBuilder.build(
      multiList.items.single,
      ProductPrintBuildOptions(
        currencies: multiList.currencies,
        priceLists: multiList.priceLists,
        selection: ProductPrintSelection(
          priceListIds: [20, 21],
          currencyIds: [1, 2],
        ),
      ),
    );

    final all = (result.record['priceAll'] as PrintListValue).values;
    expect(all, hasLength(4));
    expect(all[0], startsWith('Retail: '));
    expect(all[1], startsWith('Retail: ≈ '));
    expect(all[2], startsWith('Wholesale: '));
    expect(all[3], startsWith('Wholesale: ≈ '));
    expect((result.record['price'] as PrintMoneyValue).approximate, isFalse);
    expect(result.priceStatus, 'ok');
  });

  test('RPC-filtered barcodes are valid without an is_active property', () {
    final barcodeData = ProductPrintData.fromJson({
      'items': [
        {
          ...item.json,
          'barcodes': [
            {
              'barcode': 'ABC123',
              'barcode_type': 'CODE128',
              'is_primary': true,
              'source': 'factory',
            },
          ],
        },
      ],
    });
    final record = ProductPrintRecordBuilder.build(
      barcodeData.items.single,
      ProductPrintBuildOptions(
        currencies: barcodeData.currencies,
        priceLists: barcodeData.priceLists,
        selection: ProductPrintSelection(),
      ),
    ).record;
    expect((record['barcode'] as PrintBarcodeValue).value, 'ABC123');
  });

  test('name modes keep color and size labels without optional parts', () {
    final record = ProductPrintRecordBuilder.build(
      item,
      ProductPrintBuildOptions(
        currencies: data.currencies,
        priceLists: data.priceLists,
        selection: ProductPrintSelection(
          colorMode: ProductPrintColorMode.name,
          sizeMode: ProductPrintSizeMode.name,
        ),
      ),
    ).record;
    expect((record['color'] as PrintTextValue).value, 'Blue');
    expect((record['size'] as PrintTextValue).value, 'Large');
    expect(record['colorParts'], isNull);
  });

  test('rate-missing values are not exposed as prices', () {
    final rateMissing = ProductPrintData.fromJson({
      'currencies': [
        {'id': 1, 'code': 'EUR', 'decimal_places': 2},
      ],
      'items': [
        {
          ...item.json,
          'prices': [
            {
              'price_list_id': 20,
              'status': 'ok',
              'values': [
                {
                  'currency_id': 1,
                  'amount': null,
                  'approximate': false,
                  'status': 'rate_missing',
                },
              ],
            },
          ],
        },
      ],
    });
    final result = ProductPrintRecordBuilder.build(
      rateMissing.items.single,
      ProductPrintBuildOptions(
        currencies: rateMissing.currencies,
        priceLists: rateMissing.priceLists,
        selection: ProductPrintSelection(
          priceListIds: [20],
          currencyIds: [1],
        ),
      ),
    );
    expect(result.record['price'], isNull);
    expect(result.priceStatus, 'rate_missing');
  });

  test('a missing selected price list does not create a price value', () {
    final result = ProductPrintRecordBuilder.build(
      item,
      ProductPrintBuildOptions(
        currencies: data.currencies,
        priceLists: data.priceLists,
        selection: ProductPrintSelection(
          priceListIds: [999],
          currencyIds: [1],
        ),
      ),
    );
    expect(result.record['price'], isNull);
    expect(result.priceStatus, 'missing');
  });

  test('unavailable prices do not create price values', () {
    final unavailable = ProductPrintData.fromJson({
      'currencies': [
        {'id': 1, 'code': 'EUR', 'decimal_places': 2},
      ],
      'items': [
        {
          ...item.json,
          'prices': [
            {'price_list_id': 20, 'status': 'unavailable', 'values': []},
          ],
        },
      ],
    });
    final result = ProductPrintRecordBuilder.build(
      unavailable.items.single,
      ProductPrintBuildOptions(
        currencies: unavailable.currencies,
        priceLists: unavailable.priceLists,
        selection: ProductPrintSelection(
          priceListIds: [20],
          currencyIds: [1],
        ),
      ),
    );
    expect(result.record['price'], isNull);
    expect(result.priceStatus, 'unavailable');
  });
}
