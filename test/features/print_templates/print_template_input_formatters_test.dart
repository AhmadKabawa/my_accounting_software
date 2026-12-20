import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/print_templates/presentation/editor/print_template_input_formatters.dart';

void main() {
  test('integer formatter rejects fractional and non-numeric values', () {
    const oldValue = TextEditingValue(text: '12');
    final invalid = PrintTemplateInputFormatters.integer.formatEditUpdate(
      oldValue,
      const TextEditingValue(text: '12.5'),
    );
    expect(invalid, oldValue);
    final valid = PrintTemplateInputFormatters.integer.formatEditUpdate(
      oldValue,
      const TextEditingValue(text: '125'),
    );
    expect(valid.text, '125');
  });

  test('decimal formatter rejects malformed values without losing prior text', () {
    const oldValue = TextEditingValue(text: '12.5');
    final invalid = PrintTemplateInputFormatters.decimal.formatEditUpdate(
      oldValue,
      const TextEditingValue(text: '12..5'),
    );
    expect(invalid, oldValue);
    final valid = PrintTemplateInputFormatters.decimal.formatEditUpdate(
      oldValue,
      const TextEditingValue(text: '13.25'),
    );
    expect(valid.text, '13.25');
  });

  test('optional decimal formatter permits clearing an image width', () {
    const oldValue = TextEditingValue(text: '20');
    final cleared = PrintTemplateInputFormatters.optionalDecimal.formatEditUpdate(
      oldValue,
      const TextEditingValue(text: ''),
    );
    expect(cleared.text, isEmpty);
  });
}
