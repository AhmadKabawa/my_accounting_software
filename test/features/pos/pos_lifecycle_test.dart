import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/network_info/network_info.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';
import 'package:accounting_software/app/features/pos/data/pos_repository.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_controller.dart';

class _Access extends Mock implements AccessCubit {}

class _Api extends Mock implements IApiClient {}

class _Network implements NetworkInfo {
  @override
  Future<bool> get isConnected async => true;
}

class _Storage implements StorageService {
  final values = <String, Object?>{};
  @override
  Future<void> write<T>(StorageKey key, T value) async {
    values[key.value] = value;
  }

  @override
  Future<T?> read<T>(StorageKey key) async => values[key.value] as T?;
  @override
  Future<void> delete(StorageKey key) async {
    values.remove(key.value);
  }

  @override
  Future<void> clearAll() async {
    values.clear();
  }

  @override
  Future<bool> containsKey(StorageKey key) async =>
      values.containsKey(key.value);
}

class _Repo extends PosRepository {
  _Repo() : super(_Api());
  bool opened = false;
  int lookups = 0, submissions = 0;
  PosJson? posted;
  final drafts = <String, PosJson>{};
  static const shift = {
    'id': 7,
    'pos_terminal_id': 8,
    'cashier_user_id': 'cashier',
    'opened_at': '2026-12-26T08:00:00Z',
    'pos_terminals': {'name': 'Till', 'branch_id': 1},
  };
  static const variant = {
    'variant_id': 10,
    'product_id': 1,
    'warehouse_id': 2,
    'currency_id': 3,
    'unit_price': '12.50',
    'available': '100',
    'product_name': 'Test item',
    'sku': 'ABC',
  };
  @override
  Future<List<PosShiftSession>> sessions(
    String user, {
    bool manager = false,
  }) async => [if (opened) PosShiftSession(shift)];
  @override
  Future<List<PosJson>> currencies() async => [
    {
      'id': 3,
      'code': 'BASE',
      'decimal_places': 2,
      'rounding_method': 'HALF_UP',
      'is_active': true,
    },
  ];
  @override
  Future<List<PosJson>> lists(
    int branch,
    int terminal, {
    int? customer,
  }) async => [
    {
      'price_list_id': 5,
      'currency_id': 3,
      'is_default': true,
      'name': 'Retail',
    },
  ];
  @override
  Future<List<PosVariant>> catalog(
    int session,
    int list,
    String query, {
    bool barcode = false,
    bool available = true,
    int? category,
    String? color,
    String? size,
    int offset = 0,
    int? product,
    int? invoiceCurrency,
  }) async {
    lookups++;
    return [PosVariant(variant)];
  }

  @override
  Future<PosJson> rpc(String name, PosJson args) async {
    switch (name) {
      case 'pos_open_shift':
        opened = true;
        return {'session_id': 7, 'status': 'OPEN'};
      case 'pos_sale_policy':
        return {'discount_cap_percent': '10', 'exceptional': false};
      case 'pos_read_draft':
        return drafts[args['p_uuid']]!;
      default:
        throw StateError(name);
    }
  }

  @override
  Future<PosJson> save(int session, PosBasket basket) async {
    final result = <String, dynamic>{
      'uuid': basket.uuid,
      'price_list_id': basket.listId,
      'currency_id': basket.currency,
      'customer_id': basket.customerId,
      'discount': basket.discount,
      'updated_at': '2026-12-26T08:01:00Z',
      'total_amount': basket.estimate.amount.toString(),
      'items': [
        for (final line in basket.lines)
          {...line.variant.json, ...line.toRequest()},
      ],
    };
    drafts[basket.uuid] = result;
    return result;
  }

  @override
  Future<PosJson> checkout(PosJson request) async {
    submissions++;
    final draft = drafts[request['p_uuid']]!;
    posted = {
      ...draft,
      'status': 'POSTED',
      'invoice_number': 'POS-1',
      'paid': draft['total_amount'],
      'remaining': '0',
    };
    throw TimeoutException('response lost after commit');
  }

  @override
  Future<PosJson> status(String uuid) async =>
      posted ?? {'status': 'NOT_FOUND'};
}

void main() {
  test(
    'cashier open, repeated scan, hold/resume, safe checkout recovery and new sale',
    () async {
      final access = _Access();
      const snapshot = AccessSnapshot(
        userId: 'cashier',
        username: 'Cashier',
        email: null,
        isSuperAdmin: false,
        roles: [],
        permissions: {
          Permission('pos.session'),
          Permission('sales.create'),
          Permission('sales.post'),
          Permission('finance.payments'),
        },
        branches: [
          AccessBranch(
            id: 1,
            code: 'B',
            name: 'Branch',
            canView: true,
            canOperate: true,
          ),
        ],
        warehouses: [],
        posTerminals: [
          AccessPosTerminal(
            id: 8,
            code: 'T',
            name: 'Till',
            branchId: 1,
            isDefault: true,
          ),
        ],
      );
      when(() => access.state).thenReturn(
        const AccessState(
          status: AccessStatus.ready,
          snapshot: snapshot,
          selectedBranchId: 1,
        ),
      );
      for (final code in [
        'pos.session',
        'sales.create',
        'sales.post',
        'finance.payments',
      ]) {
        when(() => access.canOperate(Permission(code))).thenReturn(true);
      }
      when(
        () => access.canOperate(const Permission('pos.manage')),
      ).thenReturn(false);
      when(
        () => access.canOperate(const Permission('accounting.post')),
      ).thenReturn(false);
      final repo = _Repo(), store = _Storage();
      final c = PosController(
        repo: repo,
        access: access,
        storage: store,
        network: _Network(),
      );
      addTearDown(c.close);
      await c.load();
      await c.open(8, [
        {'currency_id': 3, 'amount': '0'},
      ], posUuid());
      expect(c.session, 7);
      await Future.wait([c.scan('ABC'), c.scan('ABC')]);
      expect(c.basket!.lines.single.quantity.toString(), '2');
      expect(repo.lookups, 1);
      final uuid = c.basket!.uuid;
      await c.hold();
      expect(c.basket!.lines, isEmpty);
      await c.resumeHeld(uuid);
      expect(c.basket!.estimate.amount.toString(), '25');
      await c.save();
      await c.submit({
        'p_session': 7,
        'p_uuid': uuid,
        'p_items': c.basket!.items,
        'p_expected_total': '25',
      });
      expect(repo.submissions, 1);
      expect(c.basket!.receipt!['invoice_number'], 'POS-1');
      expect(c.basket!.pending, isNull);
      await c.newSale();
      expect(c.basket!.uuid, isNot(uuid));
      expect(c.basket!.lines, isEmpty);
      expect(store.values, isNotEmpty);
    },
  );
}
