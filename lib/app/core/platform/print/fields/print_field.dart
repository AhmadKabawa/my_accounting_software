import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';

import '../template/print_image_asset_loader.dart';

enum PrintFieldType { text, money, barcode, list, image }

final class PrintFieldDefinition {
  const PrintFieldDefinition({
    required this.id,
    required this.group,
    required this.type,
    required this.labelKey,
    this.required = false,
  });

  final String id;
  final String group;
  final PrintFieldType type;
  final AppKey labelKey;
  final bool required;
}

sealed class PrintValue {
  const PrintValue();
}

final class PrintImageValue extends PrintValue {
  const PrintImageValue(this.reference);
  final PrintImageReference reference;
}

final class PrintTextValue extends PrintValue {
  const PrintTextValue(this.value);

  final String value;
}

final class PrintMoneyValue extends PrintValue {
  const PrintMoneyValue(this.value, this.display, {this.approximate = false, this.rateAt, this.strikeThrough = false});

  final Money value;
  final CurrencyDisplay display;
  final bool approximate;
  final bool strikeThrough;
  final String? rateAt;

  String get _rateSuffix => approximate && rateAt != null && rateAt!.isNotEmpty ? ' ($rateAt)' : '';

  /// Keep the approximation sign before the digits even with an Arabic suffix.
  String formatForPrint() {
    if (!approximate) return format();
    final amount = AmountFormatter.format(
      value,
      currency: display,
      bidiIsolate: false,
    );
    return '${AmountFormatter.leftToRightIsolate}≈ $amount${AmountFormatter.popDirectionalIsolate}$_rateSuffix';
  }

  String format() {
    final formatted = AmountFormatter.format(value, currency: display);
    return approximate ? '≈ $formatted$_rateSuffix' : formatted;
  }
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
  PrintRecord(Map<String, PrintValue> values, {this.copies = 1})
    : values = Map.unmodifiable(values);

  final Map<String, PrintValue> values;
  final int copies;

  PrintValue? operator [](String fieldId) => values[fieldId];
}

final class PrintFieldRegistry {
  PrintFieldRegistry(Iterable<PrintFieldDefinition> definitions)
    : _definitions = Map.unmodifiable({
        for (final item in definitions) item.id: item,
      }) {
    if (_definitions.length != definitions.length) {
      throw ArgumentError('Print field ids must be unique.');
    }
  }

  final Map<String, PrintFieldDefinition> _definitions;

  PrintFieldDefinition? operator [](String id) => _definitions[id];

  Iterable<PrintFieldDefinition> get definitions => _definitions.values;
}
