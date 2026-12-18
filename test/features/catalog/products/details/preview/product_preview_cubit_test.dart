import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/domain/entities/product_preview_data.dart';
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
  late StreamController<AccessState> accessEvents;
  var canViewPrice = false;

  setUp(() {
    hub = ProductPreviewHub();
    snapshots = ProductPreviewSnapshotStore(hub);
    accessCubit = _MockAccessCubit();
    accessEvents = StreamController<AccessState>.broadcast();
    canViewPrice = false;
    when(() => accessCubit.stream).thenAnswer((_) => accessEvents.stream);
    when(
      () => accessCubit.can(const Permission('pricing.view')),
    ).thenAnswer((_) => canViewPrice);
  });

  tearDown(() async {
    await accessEvents.close();
    await snapshots.close();
    await hub.close();
  });

  test(
    'starts from page summary and reacts to each newly published slice',
    () async {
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
      expect(
        cubit.state.data?.priceAccess,
        ProductPreviewPriceAccess.restricted,
      );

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
    },
  );

  test('re-evaluates pricing.view when the access snapshot changes', () async {
    final cubit = ProductPreviewCubit(
      params: ProductPreviewCubitParams(
        snapshots: snapshots,
        productStatus: ProductStatus.draft,
        productName: 'VAUDE Aqua Suit',
      ),
      accessCubit: accessCubit,
    );
    addTearDown(cubit.close);

    expect(cubit.state.data?.priceAccess, ProductPreviewPriceAccess.restricted);

    canViewPrice = true;
    final updated = cubit.stream.firstWhere(
      (state) => state.data?.priceAccess == ProductPreviewPriceAccess.visible,
    );
    accessEvents.add(const AccessState(status: AccessStatus.ready));
    await updated;

    expect(cubit.state.data?.price, isNull);
    expect(cubit.state.data?.priceAccess, ProductPreviewPriceAccess.visible);
  });
}
