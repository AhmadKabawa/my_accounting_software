import 'package:decimal/decimal.dart';

class Currency {
  const Currency({
    required this.id,
    required this.code,
    required this.name,
    this.symbol,
    this.countryId,
    this.countryName,
    required this.decimalPlaces,
    required this.roundingIncrement,
    required this.roundingMethod,
    required this.isBase,
    required this.isActive,
    this.createdAt,
  });
  final int id, decimalPlaces;
  final String code, name, roundingMethod;
  final String? symbol, countryName;
  final int? countryId;
  final Decimal roundingIncrement;
  final bool isBase, isActive;
  final DateTime? createdAt;
}
