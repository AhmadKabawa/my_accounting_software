import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_formatter.dart';

void main() {
  test('converts UTC instants to fixed Syria UTC+3 without DST', () {
    final value = AppDateFormatter.toSyria(DateTime.utc(2026, 1, 1, 0, 30));

    expect(value.year, 2026);
    expect(value.month, 1);
    expect(value.day, 1);
    expect(value.hour, 3);
    expect(value.minute, 30);
    expect(value.isUtc, isFalse);
  });
}
