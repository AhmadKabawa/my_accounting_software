import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/finance/currencies/data/models/currency_model.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/validation/currency_draft_validator.dart';
void main(){
 test('currency model parses country and decimal rounding increment without double',(){
  final model=CurrencyModel.fromJson({'id':3,'code':'USD','name':'US Dollar','symbol':'\,'country_id':840,'country':{'name':'United States'},'decimal_places':2,'rounding_increment':'0.05','rounding_method':'HALF_UP','is_base':true,'is_active':true,'created_at':'2026-01-01T00:00:00Z'});
  final entity=model.toEntity();
  expect(entity.countryId,840);expect(entity.countryName,'United States');expect(entity.roundingIncrement,Decimal.parse('0.05'));expect(entity.isBase,isTrue);
 });
 test('currency validation enforces uppercase and decimal-place range',(){
  expect(CurrencyDraftValidator.codeCase('usd'),CurrencyValidationIssue.invalidCodeCase);
  expect(CurrencyDraftValidator.codeCase('USD'),isNull);
  expect(CurrencyDraftValidator.decimalPlaces('0'),isNull);
  expect(CurrencyDraftValidator.decimalPlaces('8'),isNull);
  expect(CurrencyDraftValidator.decimalPlaces('9'),CurrencyValidationIssue.invalidDecimalPlaces);
 });
 test('rounding increment is non-negative, <= 6 decimal places and within numeric precision',(){
  expect(CurrencyDraftValidator.roundingIncrement('0'),isNull);
  expect(CurrencyDraftValidator.roundingIncrement('0.000001'),isNull);
  expect(CurrencyDraftValidator.roundingIncrement('-0.01'),CurrencyValidationIssue.invalidRoundingIncrement);
  expect(CurrencyDraftValidator.roundingIncrement('0.0000001'),CurrencyValidationIssue.invalidRoundingIncrement);
 });
}
,'country_id':840,'country':{'name':'United States'},'decimal_places':2,'rounding_increment':'0.05','rounding_method':'HALF_UP','is_base':true,'is_active':true,'created_at':'2026-01-01T00:00:00Z'});
  final entity=model.toEntity();
  expect(entity.countryId,840);expect(entity.countryName,'United States');expect(entity.roundingIncrement,Decimal.parse('0.05'));expect(entity.isBase,isTrue);
 });
 test('currency validation enforces uppercase and decimal-place range',(){
  expect(CurrencyDraftValidator.codeCase('usd'),CurrencyValidationIssue.invalidCodeCase);
  expect(CurrencyDraftValidator.codeCase('USD'),isNull);
  expect(CurrencyDraftValidator.decimalPlaces('0'),isNull);
  expect(CurrencyDraftValidator.decimalPlaces('8'),isNull);
  expect(CurrencyDraftValidator.decimalPlaces('9'),CurrencyValidationIssue.invalidDecimalPlaces);
 });
 test('rounding increment is non-negative, <= 6 decimal places and within numeric precision',(){
  expect(CurrencyDraftValidator.roundingIncrement('0'),isNull);
  expect(CurrencyDraftValidator.roundingIncrement('0.000001'),isNull);
  expect(CurrencyDraftValidator.roundingIncrement('-0.01'),CurrencyValidationIssue.invalidRoundingIncrement);
  expect(CurrencyDraftValidator.roundingIncrement('0.0000001'),CurrencyValidationIssue.invalidRoundingIncrement);
 });
}
