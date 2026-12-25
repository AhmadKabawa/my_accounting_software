import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/display_preferences.dart';
import 'package:accounting_software/app/features/system_settings/data/repositories/display_preferences_remote.dart';

void main() {
  final raw = {
    'scope': 'GLOBAL', 'primary_currency_id': 1, 'secondary_currency_id': 2,
    'display_mode': 'PRIMARY_WITH_TOOLTIP', 'print_mode': 'SINGLE',
    'currencies': [
      {'id': 1, 'code': 'USD', 'name': 'US Dollar'},
      {'id': 2, 'code': 'SYP', 'name': 'Syrian Pound'},
    ],
  };
  test('local swap is reversible and does not modify original preferences', () {
    final prefs = DisplayPreferencesRemote.parse(raw);
    expect(prefs.valid, isTrue);
    expect(prefs.swapped().primary, 2);
    expect(prefs.swapped().secondary, 1);
    expect(prefs.swapped().swapped(), prefs);
    expect(prefs.primary, 1);
  });
  test('reject unsupported modes and invalid combinations', () {
    final prefs = DisplayPreferencesRemote.parse(raw);
    expect(prefs.copyWith(primary: 2).valid, isFalse);
    expect(prefs.copyWith(secondary: () => null).valid, isFalse);
    expect(prefs.copyWith(secondary: () => null, displayMode: MoneyDisplayMode.primaryOnly).valid, isTrue);
    expect(() => DisplayPreferencesRemote.parse({...raw, 'display_mode': 'UNKNOWN'}), throwsFormatException);
  });
}
