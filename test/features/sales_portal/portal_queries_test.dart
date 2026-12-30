import 'package:accounting_software/app/features/pos/domain/pos_portal_models.dart';
import 'package:accounting_software/app/features/sales_portal/domain/portal_cart_models.dart';
import 'package:accounting_software/app/features/sales_portal/domain/portal_catalog_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('catalog preserves filters on paging, only sort and size on clear', () {
    const query = PortalCatalogQuery(
      brandIds: {9},
      onlyAvailable: true,
      sort: PortalSort.newest,
    );
    final third = query.withPageSize(30).withPage(3);
    expect(third.offset, 60);
    expect(third.page, 3);
    expect(third.brandIds, {9});
    expect(third.withSearch(' top ').search, 'top');
    expect(third.withSearch('top').page, 1);
    expect(third.cleared().sort, query.sort);
    expect(third.cleared().pageSize, 30);
    expect(third.cleared().hasActiveFilters, isFalse);
  });
  test('order and inbox searches restart and clearing keeps order', () {
    final carts = PortalCartsQuery(
      day: DateTime(2026),
      ascending: true,
      sort: PortalCartSort.orderNo,
    ).withPage(2);
    expect(carts.withSearch('9').offset, 0);
    expect(carts.cleared().day, isNull);
    expect(carts.cleared().ascending, isTrue);
    const inbox = PosPortalInboxQuery(ascending: false, offset: 24);
    expect(inbox.withSearch('8').offset, 0);
    expect(inbox.cleared().ascending, isFalse);
    expect(inbox.withPageSize(10).page, 1);
  });
  test('a fresh draft has a v4 uuid', () {
    final uuid = newPortalCartUuid();
    expect(
      uuid,
      matches(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      ),
    );
    expect(newPortalCartUuid(), isNot(uuid));
  });
}
