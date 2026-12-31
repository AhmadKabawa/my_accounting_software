import 'package:accounting_software/app/features/sales_portal/presentation/routing/portal_lock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('customer routes exclude employee tools and alternate branches', () {
    for (final path in ['/sales-portal', '/sales-portal/products/12']) {
      expect(PortalLock.permits(Uri.parse(path)), isTrue);
    }
    for (final path in [
      '/sales-portal/cart',
      '/sales-portal/orders',
      '/sales-portal/settings',
      '/sales-portal?branch=2',
      '/sales-portal/products/1?audience=staff',
      '/sales-portal/products/0',
      '/pos/sale',
      '/costs',
      '/',
    ]) {
      expect(PortalLock.permits(Uri.parse(path)), isFalse, reason: path);
    }
  });
}
