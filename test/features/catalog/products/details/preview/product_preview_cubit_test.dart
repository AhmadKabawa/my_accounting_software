import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/cubit/product_preview_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/cubit/product_preview_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';

class _MockAccessCubit extends Mock implements AccessCubit {}

void main() {
  late ProductPreviewHub hub;
  late ProductPreviewSnapshotStore snapshots;
  late _MockAccessCubit accessCubit;

  setUp(() {
    hub = ProductPreviewHub();
    snapshots = ProductPreviewSnapshotStore(hub);
    accessCubit = _MockAccessCubit();
    when(() => accessCubit.stream).thenAnswer((_) => const Stream<AccessState>.empty());
    when(() => accessCubit.can(const Permission('pricing.view'))).thenReturn(false);
  });

  tearDown(() async {
    await snapshots.close();
    await hub.close();
  });

  test('snapshot store retains the latest status from every step producer', () async {
    hub.publish(const StepStatusSlice(1, true, 0, source: 'identity'));
    hub.publish(const StepStatusSlice(2, false, 1, source: 'placement'));
    await pumpEventQueue();

    expect(snapshots.stepStatuses, hasLength(2));
    expect(snapshots.stepStatuses.map((slice) => slice.step), [1, 2]);
  });

  test('starts from page summary and reacts to each newly published slice', () async {
    hub.publish(IdentityPreviewSlice({
      'name': '',
      'model_code': null,
      'brand_name': null,
    }));
    await pumpEventQueue();
    final cubit = ProductPreviewCubit(
      params: ProductPreviewCubitParams(
        snapshots: snapshots,
        productStatus: ProductStatus.draft,
        productName: 'VAUDE Aqua Suit',
        modelCode: 'AS-01',
        brandName: 'VAUDE',
        fallbackVariantCount: 4,
      ),
      accessCubit: accessCubit,
    );
    addTearDown(cubit.close);

    expect(cubit.state.status, ProductPreviewLoadStatus.ready);
    expect(cubit.state.data?.name, 'VAUDE Aqua Suit');
    expect(cubit.state.data?.variantCount, 4);
    expect(cubit.state.data?.priceAccess, ProductPreviewPriceAccess.restricted);

    final updated = cubit.stream.firstWhere(
      (state) => state.data?.colors.length == 1,
    );
    hub.publish(
      ColorsPreviewSlice([
        {
          'key': 'id:9',
          'id': 9,
          'name': 'Black',
          'parts': [
            {
              'part_name': 'Main',
              'components': [
                {'color_name': 'Black', 'hex': '#000000', 'percentage': 100},
              ],
            },
          ],
        },
      ]),
    );
    await updated;

    expect(cubit.state.data?.colors.single.name, 'Black');
    expect(cubit.state.status, ProductPreviewLoadStatus.ready);
  });
}
