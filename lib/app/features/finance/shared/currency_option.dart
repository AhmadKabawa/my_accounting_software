import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';

class CurrencyOption extends Equatable {
  const CurrencyOption({
    required this.id,
    required this.code,
    required this.name,
    this.symbol,
    required this.isActive,
    required this.decimalPlaces,
    required this.roundingIncrement,
    required this.roundingMethod,
  });
  factory CurrencyOption.fromCurrency(Currency c) => CurrencyOption(
    id: c.id,
    code: c.code,
    name: c.name,
    symbol: c.symbol,
    isActive: c.isActive,
    decimalPlaces: c.decimalPlaces,
    roundingIncrement: c.roundingIncrement.toString(),
    roundingMethod: c.roundingMethod,
  );
  final int id, decimalPlaces;
  final String code, name, roundingIncrement, roundingMethod;
  final String? symbol;
  final bool isActive;
  @override
  List<Object?> get props => [
    id,
    code,
    name,
    symbol,
    isActive,
    decimalPlaces,
    roundingIncrement,
    roundingMethod,
  ];
}
