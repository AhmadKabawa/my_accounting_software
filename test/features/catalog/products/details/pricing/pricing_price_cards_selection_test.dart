import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_price_cards_selection.dart';

typedef _Variant = ({
  int id,
  bool active,
  String? color,
  String? size,
});

void main() {
  const variants = <_Variant>[
    (id: 1, active: true, color: 'Red', size: 'S'),
    (id: 2, active: true, color: 'Blue', size: 'M'),
    (id: 3, active: true, color: 'Red', size: 'M'),
    (id: 4, active: false, color: 'Red', size: 'S'),
  ];

  List<int> select(
    PriceCardSelectionMode mode, {
    String? color,
    String? size,
    Set<int> manualIds = const {},
    Set<int> scannedIds = const {},
  }) =>
      PriceCardSelection.filter(
        variants: variants,
        mode: mode,
        isActive: (variant) => variant.active,
        idOf: (variant) => variant.id,
        colorOf: (variant) => variant.color,
        sizeOf: (variant) => variant.size,
        color: color,
        size: size,
        manualIds: manualIds,
        scannedIds: scannedIds,
      ).map((variant) => variant.id).toList();

  test('all and color selection include only active variants', () {
    expect(select(PriceCardSelectionMode.all), [1, 2, 3]);
    expect(select(PriceCardSelectionMode.color), isEmpty);
    expect(select(PriceCardSelectionMode.size), isEmpty);
    expect(select(PriceCardSelectionMode.color, color: 'Red'), [1, 3]);
  });

  test('size, manual, and scan selection use their own criteria', () {
    expect(select(PriceCardSelectionMode.size, size: 'M'), [2, 3]);
    expect(
      select(PriceCardSelectionMode.manual, manualIds: {3}),
      [3],
    );
    expect(
      select(PriceCardSelectionMode.scan, scannedIds: {2}),
      [2],
    );
  });

  test('price exclusions distinguish missing price from missing exchange rate', () {
    expect(
      priceCardExclusionReason(
        hasPrice: false,
        hasApprovedExchangeRate: true,
      ),
      PriceCardExclusionReason.missingPrice,
    );
    expect(
      priceCardExclusionReason(
        hasPrice: true,
        hasApprovedExchangeRate: false,
      ),
      PriceCardExclusionReason.missingExchangeRate,
    );
    expect(
      priceCardExclusionReason(
        hasPrice: false,
        hasApprovedExchangeRate: false,
      ),
      PriceCardExclusionReason.missingExchangeRate,
    );
    expect(
      priceCardExclusionReason(
        hasPrice: true,
        hasApprovedExchangeRate: true,
      ),
      isNull,
    );
  });
}
