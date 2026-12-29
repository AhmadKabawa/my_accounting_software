import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/date/syria_time.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_formatter.dart';

void main() {
  test('converts UTC instants to fixed Syria UTC+3 without DST', () {
    final value = AppDateFormatter.toSyria(DateTime.utc(2026, 1, 1, 0, 30));

    expect(value.year, 2026);
    expect(value.month, 1);
    expect(value.day, 1);
    expect(value.hour, 3);
    expect(value.minute, 30);
    expect(value.isUtc, isTrue);
  });

  test('preserves the public offset and wall-clock conversion facade', () {
    const offset = AppDateFormatter.syriaOffset;
    final instant = DateTime.utc(2026, 12, 31, 21);

    expect(offset, const Duration(hours: 3));
    expect(offset, SyriaTime.offset);
    expect(AppDateFormatter.toSyria(instant), DateTime.utc(2027, 1, 1));
    expect(
      AppDateFormatter.toSyria(instant.toLocal()),
      SyriaTime.toWallClock(instant),
    );
    expect(AppDateFormatter.toSyria(instant).isUtc, isTrue);
  });
}
