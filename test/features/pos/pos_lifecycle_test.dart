import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/network_info/network_info.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';
import 'package:accounting_software/app/features/pos/data/pos_repository.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_controller.dart';

import 'package:accounting_software/app/features/pos/presentation/pos_shift_open.dart';

import '../../helpers/localized_app.dart';
import 'pos_cashier_test_fixture.dart' show cashierController;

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
  Future<List<PosCashCurrency>> openingCurrencies(int terminal) async => [];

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

class _TransitionRepo extends _Repo {
  final policyStarted = Completer<void>();
  Completer<PosJson>? policy;
  final customerStarted = Completer<void>();
  final customerResponses = {10: Completer<PosJson>(), 20: Completer<PosJson>()};
  final customerRequests = <int>[];

  @override
  Future<PosJson> rpc(String name, PosJson args) {
    final pending = policy;
    if (name == 'pos_sale_policy' && pending != null) {
      policyStarted.complete();
      return pending.future;
    }
    return super.rpc(name, args);
  }

  @override
  Future<PosJson> customerContext(int session, int customer, int currency) {
    customerRequests.add(customer);
    if (!customerStarted.isCompleted) customerStarted.complete();
    return customerResponses[customer]!.future;
  }
}

class _LostCheckoutStatusRepo extends _Repo {
  int statusChecks = 0;

  @override
  Future<PosJson> status(String uuid) async {
    if (++statusChecks == 1) throw const NetworkFailure();
    return super.status(uuid);
  }
}

void main() {
  setUpAll(() => registerFallbackValue(const Permission('test')));

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final brightness in Brightness.values) {
        testWidgets(
          'Resume applies the shift discount cap at $width $direction $brightness',
          (tester) async {
            final locale = Locale(direction == TextDirection.rtl ? 'ar' : 'en');
            useTranslations(locale);
            setScreenSize(tester, Size(width, 800));
            final repository = _Repo();
            final session = PosShiftSession({..._Repo.shift, 'id': 9});
            final controller = cashierController(repository: repository)
              ..sessions = [session]
              ..shift = null
              ..basket = null;
            await tester.pumpWidget(
              buildTestApp(
                locale: locale,
                direction: direction,
                theme: brightness == Brightness.dark
                    ? AppTheme.dark()
                    : AppTheme.light(),
                home: Scaffold(
                  body: PosShiftOpen(
                    controller: controller,
                    onClose: (_) {},
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            final resume = find.byWidgetPredicate(
              (widget) => widget is AppButton && widget.labelKey == PosKeys.resume,
            );
            expect(resume, findsOneWidget);
            await tester.tap(resume);
            await tester.pumpAndSettle();

            expect(controller.session, 9);
            expect(controller.capPercent, posDecimal('10'));
            expect(controller.notice, isNull);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  test('checkout keeps the unresolved state when status fails and recovers the same receipt', () async {
    final repository = _LostCheckoutStatusRepo();
    final controller = cashierController(repository: repository);
    await controller.save();
    final basket = controller.basket!;
    final request = <String, dynamic>{
      'p_session': controller.session,
      'p_uuid': basket.uuid,
      'p_items': basket.items,
      'p_expected_total': basket.estimate.amount.toString(),
    };
    await controller.submit(request);
    expect(controller.notice, PosKeys.uncertain);
    expect(controller.online, isFalse);
    expect(controller.basket!.pending, request);
    expect(controller.editable, isFalse);
    expect(repository.submissions, 1);

    await controller.recover();
    expect(controller.basket!.pending, isNull);
    expect(controller.basket!.receipt!['invoice_number'], 'POS-1');
    expect(repository.submissions, 1);
    expect(repository.statusChecks, 2);
  });

  test('a failed shift transition keeps the prior cashier context intact', () async {
    final repository = _TransitionRepo()..policy = Completer<PosJson>();
    final controller = cashierController(repository: repository);
    controller.capPercent = posDecimal('4.75');
    final priorShift = controller.shift;
    final priorBasket = controller.basket;
    final priorLists = List.of(controller.priceLists);
    final newShift = PosShiftSession({..._Repo.shift, 'id': 9});

    final transition = controller.select(newShift);
    await repository.policyStarted.future;
    final exposedDuringLoad = (controller.shift, controller.basket);
    repository.policy!.completeError(TimeoutException('policy unavailable'));
    await transition;
    expect(exposedDuringLoad, (priorShift, priorBasket));
    expect(controller.shift, same(priorShift));
    expect(controller.basket, same(priorBasket));
    expect(controller.priceLists, priorLists);
    expect(controller.capPercent, posDecimal('4.75'));

    repository.policy = null;
    await controller.select(newShift);
    expect(controller.session, 9);
    expect(controller.capPercent, posDecimal('10'));
    expect(controller.basket!.uuid, isNot(priorBasket!.uuid));
    expect(controller.basket!.lines, isEmpty);
  });

  test('basket switches keep the customer context with the active basket', () async {
    final repository = _TransitionRepo();
    final controller = cashierController(repository: repository);
    final first = controller.basket!.change(customerId: 10);
    final second = PosBasket(uuid: posUuid(), listId: first.listId, currency: first.currency, customerId: 20);
    controller
      ..basket = first
      ..basketTabs.addAll([first, second])
      ..customerContext = {'customer_id': 10};

    final switching = controller.switchBasketTab(1);
    await repository.customerStarted.future;
    final exposedDuringLoad = (controller.basket!.uuid, controller.customerContext?['customer_id']);
    final overlap = controller.switchBasketTab(0);
    repository.customerResponses[10]!.complete({'customer_id': 10});
    await overlap;
    repository.customerResponses[20]!.complete({'customer_id': 20});
    await switching;

    expect(exposedDuringLoad, (first.uuid, 10));
    expect(repository.customerRequests, [20]);
    expect(controller.basket!.uuid, second.uuid);
    expect(controller.customerContext?['customer_id'], 20);
    await controller.switchBasketTab(0);
    expect(controller.basket!.uuid, first.uuid);
    expect(controller.customerContext?['customer_id'], 10);
  });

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
      expect(c.capPercent, posDecimal('10'));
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
