class CostCurrency {
  const CostCurrency({
    required this.id,
    required this.code,
    required this.name,
    this.decimalPlaces = 2,
    this.isBase = false,
  });
  final int id;
  final String code;
  final String name;
  final int decimalPlaces;
  final bool isBase;

  factory CostCurrency.fromJson(Map<String, dynamic> json) => CostCurrency(
    id: int.tryParse(json['id'].toString()) ?? 0,
    code: (json['code'] ?? '').toString(),
    name: (json['name'] ?? '').toString(),
    decimalPlaces: int.tryParse((json['decimal_places'] ?? 2).toString()) ?? 2,
    isBase: json['is_base'] == true,
  );
  String get label => '$code — $name';
}
