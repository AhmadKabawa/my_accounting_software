import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';

void main() {
  test(
    'replays the latest typed snapshots to lazily opened sections',
    () async {
      final hub = ProductPreviewHub();
      final snapshots = ProductPreviewSnapshotStore(hub);
      final identity = IdentityPreviewSlice({
        'product_type_id': 3,
        'gender_ids': [1, 2],
      });
      final variants = VariantsPreviewSlice([
        {'variant_id': 10, 'size_id': 21},
      ]);
      final latestIdentity = IdentityPreviewSlice({
        'product_type_id': 4,
        'gender_ids': [2],
      });
      final identityReceived = snapshots.stream
          .where((slice) => slice is IdentityPreviewSlice)
          .cast<IdentityPreviewSlice>()
          .first;
      final variantsReceived = snapshots.stream
          .where((slice) => slice is VariantsPreviewSlice)
          .cast<VariantsPreviewSlice>()
          .first;

      hub.publish(identity);
      hub.publish(variants);
      hub.publish(latestIdentity);
      await pumpEventQueue();

      expect(await identityReceived, same(identity));
      expect(await variantsReceived, same(variants));
      expect(snapshots.latest<IdentityPreviewSlice>(), same(latestIdentity));
      expect(snapshots.latest<VariantsPreviewSlice>(), same(variants));

      await snapshots.close();
      await hub.close();
    },
  );

  test(
    'ProductDetailsScope exposes the latest typed identity snapshot',
    () async {
      final hub = ProductPreviewHub();
      final snapshots = ProductPreviewSnapshotStore(hub);
      final scope = ProductDetailsScope(
        productId: 7,
        readOnly: false,
        canManage: true,
        registry: ProductDraftRegistry(),
        previewHub: hub,
      )..latestPreview = snapshots.latest;
      hub.publish(IdentityPreviewSlice({'name': 'Sample product'}));
      await pumpEventQueue();

      expect(
        scope.latestPreviewSlice<IdentityPreviewSlice>()?.values['name'],
        'Sample product',
      );

      await snapshots.close();
      await hub.close();
    },
  );

  test('forwards new preview slices after a consumer subscribes', () async {
    final hub = ProductPreviewHub();
    final snapshots = ProductPreviewSnapshotStore(hub);
    final identity = IdentityPreviewSlice({
      'product_type_id': 4,
      'gender_ids': [2],
    });
    final received = snapshots.stream
        .where((slice) => slice is IdentityPreviewSlice)
        .cast<IdentityPreviewSlice>()
        .first;

    hub.publish(identity);

    expect(await received, same(identity));
    expect(snapshots.latest<IdentityPreviewSlice>(), same(identity));

    await snapshots.close();
    await hub.close();
  });
}
