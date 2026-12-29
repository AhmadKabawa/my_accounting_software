import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/foundation/date/syria_time.dart';

void main() {
  test('uses the fixed UTC+3 offset across the local year boundary', () {
    final before = SyriaTime.toWallClock(
      DateTime.utc(2026, 12, 31, 20, 59, 59),
    );
    final after = SyriaTime.toWallClock(DateTime.utc(2026, 12, 31, 21));

    expect(SyriaTime.offset, const Duration(hours: 3));
    expect(before, DateTime.utc(2026, 12, 31, 23, 59, 59));
    expect(after, DateTime.utc(2027, 1, 1));
    expect(before.isUtc, isTrue);
    expect(after.isUtc, isTrue);
    expect(DateOnly.toApiString(before), '2026-12-31');
    expect(DateOnly.toApiString(after), '2027-01-01');
  });

  test('uses the instant, not the device-local calendar fields or DST', () {
    final instants = [
      DateTime.utc(2026, 1, 1, 19, 30),
      DateTime.utc(2026, 7, 1, 19, 30),
    ];

    for (final instant in instants) {
      final expected = instant.add(const Duration(hours: 3));
      expect(SyriaTime.toWallClock(instant), expected);
      expect(SyriaTime.toWallClock(instant.toLocal()), expected);
      expect(SyriaTime.toWallClock(instant.toLocal()).isUtc, isTrue);
    }
  });
}
