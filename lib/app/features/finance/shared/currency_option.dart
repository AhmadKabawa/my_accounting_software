import 'package:equatable/equatable.dart';
class CurrencyOption extends Equatable {
 const CurrencyOption({required this.id,required this.code,required this.name,this.symbol,required this.isActive,required this.decimalPlaces,required this.roundingIncrement,required this.roundingMethod});
 final int id,decimalPlaces;final String code,name,roundingIncrement,roundingMethod;final String? symbol;final bool isActive;
 @override List<Object?> get props=>[id,code,name,symbol,isActive,decimalPlaces,roundingIncrement,roundingMethod];
}