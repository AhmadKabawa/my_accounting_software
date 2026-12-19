class CostCurrency {
  const CostCurrency({
    required this.id,
    required this.code,
    required this.name,
    this.decimalPlaces = 2,
    this.isBase = false,
    this.roundingIncrement = '0',
    this.roundingMethod = 'HALF_UP',
  });
  final int id;
  final String code;
  final String name;
  final int decimalPlaces;
  final bool isBase;
  final String roundingIncrement;
  final String roundingMethod;

  factory CostCurrency.fromJson(Map<String, dynamic> json) => CostCurrency(
    id: int.tryParse(json['id'].toString()) ?? 0,
    code: (json['code'] ?? '').toString(),
    name: (json['name'] ?? '').toString(),
    decimalPlaces: int.tryParse((json['decimal_places'] ?? 2).toString()) ?? 2,
    isBase: json['is_base'] == true,
    roundingIncrement: (json['rounding_increment'] ?? '0').toString(),
    roundingMethod: (json['rounding_method'] ?? 'HALF_UP').toString(),
  );
  String get label => '$code — $name';
}
