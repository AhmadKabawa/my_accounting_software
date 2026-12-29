import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/data/product_reorder_policy_repository.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/domain/product_reorder_policy.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/product_reorder_cubit.dart';
import 'product_reorder_fixtures.dart';

void main() {
  late ProductReorderTestApi api;
  late ProductReorderCubit cubit;
  late Set<int> writable;
  late int issuedIds;
  final levels = (minimum: Decimal.zero, reorder: Decimal.parse('0.0125'));
  setUp(() {
    api = ProductReorderTestApi();
    writable = {2, 3, 8, 9};
    issuedIds = 0;
    cubit = ProductReorderCubit(
      repository: ProductReorderPolicyRepository(api),
      productId: 1,
      initialWarehouse: 2,
      canOperate: (id) => writable.contains(id),
      createRequestId: () => 'request-${++issuedIds}',
    );
  });
  tearDown(() => cubit.close());

  test(
    'v1 resolves effective quantities and distinguishes zero from unset',
    () async {
      await cubit.open();
      final policy = cubit.state.policy!;
      expect(api.reads.map((request) => request['warehouse_id']), [null, 2]);
      expect(policy.defaultLevels, (minimum: Decimal.zero, reorder: null));
      expect(policy.variants.map((row) => row.source), [
        PolicySource.productDefault,
        PolicySource.override,
        PolicySource.unitMismatch,
      ]);
      expect(policy.variants.last.levels, isNull);
      expect(policy.variants[1].levels?.minimum, Decimal.parse('1.125'));
    },
  );

  test(
    'all excludes damaged and read-only and retries identical request',
    () async {
      await cubit.open();
      api.saveFailure = ApiException.timeout();
      await cubit.save(applyToAll: true, levels: levels);
      final request = api.writes.single;
      expect(request['default'], {
        'min_quantity': '0',
        'reorder_quantity': '0.0125',
        'unit_id': 7,
      });
      expect(request['warehouses'], [
        {'warehouse_id': 2, 'expected_revision': 4},
        {'warehouse_id': 8, 'expected_revision': 9},
      ]);
      expect(cubit.state.pending, isNotNull);
      expect(cubit.canRetry, isTrue);
      writable.remove(8);
      await cubit.retry();
      expect(api.writes, hasLength(1));
      writable.add(8);
      api.saveFailure = null;
      await cubit.retry();
      expect(api.writes, [request, request]);
      expect(issuedIds, 1);
      expect(cubit.state.pending, isNull);
      expect(cubit.state.receipt?.preservedOverrides, 3);
      expect(cubit.state.receipt?.skippedWarehouses, 1);
    },
  );

  test('conflict rereads revisions before another removal', () async {
    await cubit.open();
    api.revision = 6;
    api.saveFailure = ApiException.erp(
      errorCode: 'ERP22',
      details: 'warehouse_id=2;revision=6',
    );
    await cubit.save(applyToAll: false, levels: null, variantId: 5);
    expect(api.writes.first['overrides'], [
      {'variant_id': 5, 'remove': true},
    ]);
    expect(api.writes.first['warehouses'], [
      {'warehouse_id': 2, 'expected_revision': 4},
    ]);
    expect(cubit.state.policy?.revision, 6);
    expect(cubit.state.pending, isNull);
    expect(cubit.state.failure, isA<ValidationFailure>());
    api.saveFailure = null;
    await cubit.save(applyToAll: false, levels: null, variantId: 5);
    expect(api.writes.last['warehouses'], [
      {'warehouse_id': 2, 'expected_revision': 6},
    ]);
    expect(
      api.writes.last['request_id'],
      isNot(api.writes.first['request_id']),
    );
  });

  test(
    'mixed units permit individual overrides and forbid new defaults',
    () async {
      api.mixed = true;
      await cubit.open();
      await cubit.save(applyToAll: false, levels: levels);
      await cubit.save(applyToAll: true, levels: levels, variantId: 5);
      expect(api.writes, isEmpty);
      await cubit.save(applyToAll: false, levels: levels, variantId: 5);
      expect(api.writes.single['overrides'], [
        {'variant_id': 5, 'min_quantity': '0', 'reorder_quantity': '0.0125'},
      ]);
      expect(api.writes.single.containsKey('default'), isFalse);
    },
  );

  test(
    'requires server capability, warehouse write grant and local access',
    () async {
      api.version = 2;
      await cubit.open();
      expect(cubit.state.policy, isNull);
      expect(cubit.state.failure, isA<NotFoundFailure>());
      api.version = 1;
      api.loadFailure = ApiException.forbidden();
      await cubit.open();
      expect(cubit.state.failure, isA<PermissionFailure>());
      api.loadFailure = null;
      await cubit.open();
      await cubit.selectWarehouse(8);
      writable.remove(8);
      await cubit.save(applyToAll: false, levels: levels);
      await cubit.selectWarehouse(3);
      await cubit.save(applyToAll: false, levels: levels);
      await cubit.selectWarehouse(9);
      await cubit.save(applyToAll: false, levels: levels);
      expect(api.writes, isEmpty);
    },
  );
}
