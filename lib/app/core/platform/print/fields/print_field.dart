import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PrintFieldType { text, money, barcode, list }

final class PrintFieldDefinition {
  const PrintFieldDefinition({required this.id, required this.group, required this.type, required this.labelKey});
  final String id;
  final String group;
  final PrintFieldType type;
  final AppKey labelKey;
}

sealed class PrintValue {
  const PrintValue();
}
final class PrintTextValue extends PrintValue {
  const PrintTextValue(this.value);
  final String value;
}
final class PrintMoneyValue extends PrintValue {
  const PrintMoneyValue(this.value, this.display);
  final Money value;
  final CurrencyDisplay display;
  String format() => AmountFormatter.format(value, currency: display);
}
final class PrintBarcodeValue extends PrintValue {
  const PrintBarcodeValue(this.value);
  final String value;
}
final class PrintListValue extends PrintValue {
  PrintListValue(Iterable<String> values) : values = List.unmodifiable(values);
  final List<String> values;
}

final class PrintRecord {
  PrintRecord(Map<String, PrintValue> values) : values = Map.unmodifiable(values);
  final Map<String, PrintValue> values;
  PrintValue? operator [](String fieldId) => values[fieldId];
}

final class PrintFieldRegistry {
  PrintFieldRegistry(Iterable<PrintFieldDefinition> definitions)
      : _definitions = Map.unmodifiable({for (final item in definitions) item.id: item}) {
    if (_definitions.length != definitions.length) {
      throw ArgumentError('Print field ids must be unique.');
    }
  }

  final Map<String, PrintFieldDefinition> _definitions;
  PrintFieldDefinition? operator [](String id) => _definitions[id];
  Iterable<PrintFieldDefinition> get definitions => _definitions.values;
}