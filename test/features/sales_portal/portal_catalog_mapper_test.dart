import 'package:accounting_software/app/features/sales_portal/data/portal_catalog_mapper.dart';
import 'package:accounting_software/app/features/sales_portal/domain/portal_catalog_models.dart';
import 'package:accounting_software/app/features/sales_portal/domain/portal_common.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('transport includes server pagination, sort and filters', () {
    final q = PortalCatalogMapper.query(
      const PortalCatalogQuery(
        sort: PortalSort.priceDesc,
        ageGroupIds: {7},
      ).withPage(3),
    );
    expect(q['offset'], 48);
    expect(q['sort'], 'price_desc');
    expect(q['age_group_ids'], [7]);
  });
  test('hidden stock and no price remain opaque', () {
    final row = PortalCatalogMapper.summary({
      'product_id': '5',
      'name': 'T',
      'colors': [],
      'variant_count': '1',
      'stock': {'mode': 'hidden'},
    });
    expect(row.stock, isA<PortalHiddenStock>());
    expect(row.price, isNull);
  });
}
