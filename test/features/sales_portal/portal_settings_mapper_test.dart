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
  });
}
