import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';

class CurrencyModel {
  const CurrencyModel({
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
  final String code, name, roundingIncrement, roundingMethod;
  final String? symbol, countryName;
  final int? countryId;
  final bool isBase, isActive;
  final DateTime? createdAt;
  factory CurrencyModel.fromJson(Map<String, dynamic> j) {
    final id = j['id'] is int ? j['id'] as int : int.tryParse('${j['id']}');
    if (id == null || j['name'] is! String || j['code'] is! String)
      throw const FormatException('Invalid currency row');
    final raw = j['country'];
    final country = raw is Map<String, dynamic> ? raw : null;
    return CurrencyModel(
      id: id,
      code: j['code'] as String,
      name: j['name'] as String,
      symbol: j['symbol'] as String?,
      countryId: _int(j['country_id']),
      countryName: country?['name'] as String?,
      decimalPlaces: _int(j['decimal_places']) ?? 2,
      roundingIncrement: '${j['rounding_increment'] ?? '0'}',
      roundingMethod: '${j['rounding_method'] ?? 'HALF_UP'}',
      isBase: j['is_base'] as bool? ?? false,
      isActive: j['is_active'] as bool? ?? true,
      createdAt: DateTime.tryParse('${j['created_at'] ?? ''}'),
    );
  }
  Currency toEntity() => Currency(
    id: id,
    code: code,
    name: name,
    symbol: symbol,
    countryId: countryId,
    countryName: countryName,
    decimalPlaces: decimalPlaces,
    roundingIncrement: Decimal.parse(roundingIncrement),
    roundingMethod: roundingMethod,
    isBase: isBase,
    isActive: isActive,
    createdAt: createdAt,
  );
  static int? _int(Object? v) => v == null
      ? null
      : v is int
      ? v
      : int.tryParse('$v');
}
