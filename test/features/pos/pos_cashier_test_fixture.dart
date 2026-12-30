import 'dart:async';

import 'package:accounting_software/app/core/error/failures/failure.dart';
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
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
part 'pos_cashier_storage.part.dart';

class _Access extends Mock implements AccessCubit {}

class _Api extends Mock implements IApiClient {}

class _Network implements NetworkInfo {
  @override
  Future<bool> get isConnected async => true;
}

PosVariant _variant(int id) => PosVariant({
  'variant_id': id,
  'product_id': id,
  'warehouse_id': 2,
  'currency_id': 3,
  'unit_price': '12.50',
  'available': '100',
  'product_name': 'Item $id',
  'sku': 'SKU-$id',
  'color_name': id == 10 ? 'Red' : 'Blue',
  'size_name': id == 10 ? 'M' : 'L',
});

class CashierCheckoutHarness {
  CashierCheckoutHarness({
    this.cashAccounts = 1,
    this.total = '50.00',
    this.loseResponse = false,
    this.previewGate,
  });
  final String total;
  final bool loseResponse;
  final Completer<void>? previewGate;
  PosJson? request;
  PosJson? previewRequest;
  String remaining = '0';
  bool recovered = false;
  bool failSave = false;
  int statusChecks = 0;
  final int cashAccounts;
  int previews = 0;
  int submissions = 0;
}

class _Repo extends PosRepository {
  _Repo({
    required this.catalogHasUnavailable,
    required this.options,
    required this.hasHeldDraft,
    required this.heldCurrentPriceMissing,
    this.harness,
  }) : super(_Api());
  final bool catalogHasUnavailable;
  final bool options;
  final bool hasHeldDraft;
  final bool heldCurrentPriceMissing;
  final CashierCheckoutHarness? harness;
  int optionLoads = 0;
  @override
  Future<List<PosJson>> rows(String name, PosJson args) async {
    switch (name) {
      case 'pos_payment_accounts':
        return [
          for (var index = 0; index < (harness?.cashAccounts ?? 0); index++)
            {
              'account_id': 20 + index,
              'currency_id': 3,
              'account_name': 'Cash ${index + 1}',
              'account_type': 'CASH',
            },
        ];
      case 'pos_catalog_categories':
        return [
          {
            'category_id': 1,
            'name': 'Clothing',
            'product_count': 2,
            'sold_30d': '9',
          },
          {
            'category_id': 2,
            'name': 'Accessories',
            'product_count': 0,
            'sold_30d': '0',
          },
        ];
      case 'pos_catalog_products':
        return [
          for (final id in [10, 11])
            if ((args['p_category'] == null || args['p_category'] == 1) &&
                !(args['p_only_available'] == true &&
                    catalogHasUnavailable &&
                    id == 11))
              {
                'product_id': id,
                'name': 'Item $id',
                'category_id': 1,
                'image': null,
                'price_min': args['p_currency'] == 4 ? '25.00' : '12.50',
                'price_max': args['p_currency'] == 4 ? '25.00' : '12.50',
                'available': catalogHasUnavailable && id == 11 ? '0' : '100',
                'variant_count': options && id == 10 ? 3 : 1,
                'single_variant_id': options && id == 10 ? null : id,
                'matched_variant_id': args['p_query'] == 'SKU-$id' ? id : null,
              },
        ];
      case 'branch_stock_lookup':
        return [
          if (args['p_variant'] == 11)
            {
              'branch_name': 'North',
              'warehouse_name': 'Store',
              'quantity_available': '3',
            },
        ];
      case 'pos_product_variants':
        optionLoads++;
        if (options && args['p_product'] == 10) {
          return [
            for (final id in [10, 12, 13])
              {
                'variant_id': id,
                'color': id == 13 ? 'Blue' : 'Red',
                'size': id == 12 ? 'L' : 'M',
                'price': id == 13 ? '18.50' : '12.50',
                'available': '100',
              },
          ];
        }
        return [
          {
            'variant_id': args['p_product'],
            'color': 'Red',
            'size': 'M',
            'barcode': 'SKU-${args['p_product']}',
            'price': '12.50',
            'available': '100',
            'image': null,
          },
        ];
      case 'pos_opening_currencies':
        return [
          {'account_id': 20, 'currency_id': 3},
        ];
      case 'pos_held_drafts':
        return [
          if (hasHeldDraft)
            {
              'uuid': 'held-test-draft',
              'invoice_number': 'DRAFT-702',
              'piece_count': '1',
              'total_amount': '12.50',
              'currency_id': 3,
              'cashier': 'Cashier',
            },
        ];
      case 'get_draft_price_warnings':
        if (args['p_sale_id'] != 702) {
          throw StateError('Wrong draft ID for price warnings');
        }
        return [
          {
            'variant_id': 10,
            'price_currency_id': 3,
            'locked_price': '12.50',
            'current_price': heldCurrentPriceMissing ? null : '13.50',
          },
        ];
      case 'pos_cash_currencies':
        return [
          {'account_id': 20, 'currency_id': 3},
        ];
      case 'pos_expected_cash':
        return [
          {
            'account_id': 20,
            'currency_id': 3,
            'counted_amount': '5',
            'expected_amount': '4',
            'difference': '1',
          },
        ];
      case 'pos_reconciliations':
        return [
          {
            'id': 99,
            'session_id': 7,
            'count_date': '2026-12-26T08:00:00Z',
            'currency_id': 3,
            'expected_amount': '4',
            'counted_amount': '5',
            'difference_amount': '1',
            'status': 'POSTED',
          },
        ];
      default:
        throw StateError('Unexpected rows RPC: $name');
    }
  }

  @override
  Future<PosJson> rpc(String name, PosJson args) async {
    switch (name) {
      case 'pos_read_draft':
        if (args['p_session'] != 7 || args['p_uuid'] != 'held-test-draft') {
          throw StateError('Wrong held-draft scope');
        }
        return {
          'id': 702,
          'uuid': 'held-test-draft',
          'price_list_id': 5,
          'currency_id': 3,
          'discount': '0',
          'items': [
            {
              ..._variant(10).json,
              'product_name': 'Held coffee',
              'quantity': '1',
              'discount': '0',
            },
          ],
        };
      case 'get_product_context':
        return {
          'colors': [
            {'id': 1, 'swatch_hex': '#AB3145'},
            {'id': 2, 'swatch_hex': '#2466BB'},
          ],
          'variants': [
            for (final id in [10, 12, 13])
              {'id': id, 'color_id': id == 13 ? 2 : 1},
          ],
        };
      case 'pos_my_shift_expenses':
        if (args['p_session'] != 7) throw StateError('Wrong expense session');
        return {
          'total_count': 1,
          'unreviewed_count': 1,
          'rows': [
            {
              'id': 74,
              'reference': 'POS-EXPENSE-74',
              'category': 'Office',
              'expense_date': '2026-12-26T09:00:00Z',
              'amount': '10.25',
              'currency_id': 3,
              'currency_code': 'BASE',
              'decimal_places': 2,
              'review_status': 'PENDING',
            },
          ],
        };
      case 'pos_shift_summary':
        return {
          'invoice_count': 1,
          'held_count': 0,
          'sales': [],
          'tenders': [],
          'count_recorded': false,
        };
      case 'pos_payment_preview':
        final flow = harness;
        if (flow == null) {
          final plan = <String, dynamic>{
            'paid': '0',
            'tenders': [],
            'change': null,
          };
          return {...plan, 'total': '25', 'remaining': '25', 'plan': plan};
        }
        flow.previews++;
        flow.previewRequest = args;
        await flow.previewGate?.future;
        final plan = <String, dynamic>{
          'paid': flow.total,
          'tenders': [
            for (final tender in posRows(args['p_tenders']))
              {...tender, 'currency_id': 3, 'settled': tender['amount']},
          ],
          'change': null,
        };
        return {
          ...plan,
          'total': flow.total,
          'remaining': flow.remaining,
          'plan': plan,
        };
      case 'pos_save_draft':
        if (harness!.failSave) throw const NetworkFailure();
        return {
          'invoice_number': 'DRAFT-500',
          'uuid': args['p_uuid'],
          'price_list_id': 5,
          'currency_id': 3,
          'discount': '0',
          'total_amount': harness!.total,
          'tax': '0',
          'rounding_amount': '0',
          'items': [
            for (final item in posRows(args['p_items']))
              {..._variant(item['variant_id'] as int).json, ...item},
          ],
        };
      case 'pos_checkout':
        final checkoutFlow = harness!;
        checkoutFlow.submissions++;
        checkoutFlow.request = args;
        if (checkoutFlow.loseResponse) throw const NetworkFailure();
        return {
          'status': 'POSTED',
          'invoice_number': 'POS-QUICK-1',
          'uuid': args['p_uuid'],
          'currency_id': 3,
          'total_amount': checkoutFlow.total,
          'paid': checkoutFlow.total,
          'remaining': '0',
          'items': args['p_items'],
        };
      case 'pos_checkout_status':
        harness!.statusChecks++;
        if (harness!.recovered) {
          return {
            'status': 'POSTED',
            'uuid': args['p_uuid'],
            'invoice_number': 'POS-RECOVERED',
            'currency_id': 3,
            'total_amount': harness!.total,
          };
        }
        if (harness!.loseResponse) throw const NetworkFailure();
        return {'status': 'NOT_FOUND'};
      case 'pos_catalog_facets':
        return {
          'colors': ['Blue', 'Red'],
          'sizes': ['L', 'M'],
          'category_ids': [],
        };
      default:
        throw StateError('Unexpected RPC: $name');
    }
  }

  @override
  Future<List<PosJson>> categories() async => [];

  @override
  Future<List<PosJson>> customers(
    int session,
    String query, {
    int offset = 0,
  }) async => [
    {'id': 6, 'name': 'Alice Example', 'phone': '5550100'},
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
    if (barcode) return query == 'SKU-10' ? [_variant(10)] : [];
    if (options && product == 10) {
      return [
        _variant(10),
        for (final id in [12, 13])
          PosVariant({
            ..._variant(id).json,
            'product_id': 10,
            'color_name': id == 12 ? 'Red' : 'Blue',
            'size_name': id == 12 ? 'L' : 'M',
            'unit_price': id == 12 ? '12.50' : '18.50',
          }),
      ];
    }
    return [
      for (final id in [10, 11])
        if ((product == null || product == id) &&
            (color == null || color == _variant(id).json['color_name']))
          _variant(id),
    ];
  }
}

PosController cashierController({
  PosRepository? repository,
  bool quickAdd = false,
  int lineCount = 2,
  bool secondCurrency = false,
  bool catalogHasUnavailable = false,
  bool options = false,
  bool otherBranches = false,
  bool salesAccess = false,
  bool expenseAccess = false,
  bool hasHeldDraft = false,
  bool heldCurrentPriceMissing = false,
  CashierCheckoutHarness? checkout,
}) {
  final access = _Access();
  final snapshot = AccessSnapshot(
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
      if (expenseAccess) const Permission('finance.expenses'),
      if (salesAccess) ...{
        Permission('sales.view'),
        Permission('sales.return'),
      },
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
    AccessState(
      status: AccessStatus.ready,
      snapshot: snapshot,
      selectedBranchId: 1,
    ),
  );
  when(
    () => access.stream,
  ).thenAnswer((_) => const Stream<AccessState>.empty());
  when(() => access.can(any())).thenAnswer(
    (invocation) =>
        snapshot.permissions.contains(invocation.positionalArguments.single),
  );
  when(() => access.canOperate(any())).thenAnswer(
    (invocation) =>
        snapshot.permissions.contains(invocation.positionalArguments.single) ||
        (otherBranches &&
            invocation.positionalArguments.single ==
                const Permission('inventory.view_other_branches')) ||
        (quickAdd &&
            invocation.positionalArguments.single ==
                const Permission('parties.quick_add')),
  );
  final controller = PosController(
    repo:
        repository ??
        _Repo(
          catalogHasUnavailable: catalogHasUnavailable,
          options: options,
          hasHeldDraft: hasHeldDraft,
          heldCurrentPriceMissing: heldCurrentPriceMissing,
          harness: checkout,
        ),
    access: access,
    storage: _Storage(),
    network: _Network(),
  );
  controller
    ..sound = false
    ..shift = const PosShiftSession({
      'id': 7,
      'pos_terminal_id': 8,
      'cashier_user_id': 'cashier',
      'opened_at': '2026-12-26T08:00:00Z',
      'pos_terminals': {'name': 'Till', 'branch_id': 1},
    })
    ..basket = PosBasket(
      uuid: posUuid(),
      listId: 5,
      currency: 3,
      lines: [
        for (var id = 10; id < 10 + lineCount; id++)
          PosLine(
            variant: _variant(id),
            quantity: Decimal.fromInt(2),
            discount: Decimal.zero,
          ),
      ],
    );
  controller.currencies[3] = {
    'id': 3,
    'code': 'BASE',
    'decimal_places': 2,
    'rounding_method': 'HALF_UP',
    'is_active': true,
  };
  if (secondCurrency) {
    controller.currencies[4] = {
      'id': 4,
      'code': 'ALT',
      'decimal_places': 2,
      'rounding_method': 'HALF_UP',
      'is_active': true,
    };
  }
  controller.priceLists.add({
    'price_list_id': 5,
    'currency_id': 3,
    'name': 'Retail',
    'price_type': 'RETAIL',
    'is_default': true,
  });
  addTearDown(controller.close);
  return controller;
}

int optionLoads(PosController c) => (c.repo as _Repo).optionLoads;
