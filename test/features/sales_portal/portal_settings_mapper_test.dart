import 'package:accounting_software/app/features/sales_portal/data/portal_settings_repository_impl.dart';
import 'package:accounting_software/app/features/sales_portal/domain/portal_settings_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('branch policy keeps version verbatim and respects hidden audience', () {
    const token = '2026-12-30T00:00:00.123400+00:00';
    final result = PortalSettingsRepositoryImpl.decode({
      'branch_id': '7',
      'can_edit': false,
      'updated_at': token,
      'values': {
        'stock_display': 'level',
        'low_stock_threshold': '3',
        'other_branches': false,
        'show_unavailable': true,
        'customer_mode_price': false,
        'customer_mode_stock': 'hidden',
        'order_expiry_hours': 12,
      },
    });
    expect(result.updatedAt, token);
    expect(result.values.customerModeStock, PortalStockDisplay.hidden);
    expect(result.values.customerModePrice, isFalse);
    expect(result.canEdit, isFalse);
    expect(result.values.changesFrom(result.values), isEmpty);
    final raw = result.values.changesFrom(null);
    PortalSettingsValues read(Map<String, Object> patch) =>
        PortalSettingsRepositoryImpl.decode({
          'branch_id': 7,
          'can_edit': true,
          'updated_at': null,
          'values': {...raw, ...patch},
        }).values;
    for (final hours in [1, 168]) {
      final change = {'order_expiry_hours': hours};
      expect(read(change).changesFrom(result.values), change);
    }
    for (final threshold in [0, 1000]) {
      expect(read({'low_stock_threshold': threshold}).valid, isTrue);
    }
    for (final patch in <Map<String, Object>>[
      {'customer_mode_stock': 'exact'},
      {'order_expiry_hours': 0},
      {'order_expiry_hours': 169},
      {'low_stock_threshold': -1},
      {'low_stock_threshold': 1001},
    ]) {
      expect(() => read(patch), throwsFormatException);
    }
  });
}
