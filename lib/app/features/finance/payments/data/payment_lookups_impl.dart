import "package:decimal/decimal.dart";
import "../domain/payment_allocation_plan.dart";
import "package:accounting_software/app/core/foundation/money/money.dart";
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';

import '../domain/payment_lookups.dart';

class PaymentLookupsImpl implements PaymentLookups {
  PaymentLookupsImpl(this.api, {this.preferences});
  final StorageService? preferences;
  final IApiClient api;
  @override
  final parties = <int, String>{};
  @override
  final accounts = <int, String>{};
  @override
  final codes = <int, String>{};
  @override
  final reasons = <int, String>{};
  @override
  final supplierParties = <int>{};
  @override
  final customerParties = <int>{};
  @override
  final rounding = <int, MoneyRounding>{};
  @override
  final reasonTypes = <int, String?>{};
  @override
  final policy = <String, String>{};
  @override
  late int base;
  Future<List<Map<String, dynamic>>> rows(
    String table,
    String fields, [
    Map<String, String> filters = const {},
  ]) async {
    final result = await api.get<List<Map<String, dynamic>>>(
      AppEndpoint('/rest/v1/$table'),
      queryParameters: {'select': fields, ...filters},
      fromJsonList: (r) => r.cast<Map<String, dynamic>>(),
    );
    return result.when(
      success: (v) => v,
      failure: (e) => throw ExceptionMapper.map(e),
    );
  }

  @override
  Future<int> supplierParty(int id) async =>
      (await rows('suppliers', 'party_id', {'id': 'eq.$id'})).single['party_id']
          as int;
  StorageKey _choice(
    String user,
    int branch,
    PaymentVoucherType type,
    String field,
  ) => StorageKey('finance.payment.$user.$branch.${type.name}.$field');

  @override
  Future<(int?, int?)> lastChoices(
    String? user,
    int branch,
    PaymentVoucherType type,
  ) async {
    if (user == null || preferences == null) return (null, null);
    try {
      return (
        await preferences!.read<int>(_choice(user, branch, type, 'cash')),
        await preferences!.read<int>(_choice(user, branch, type, 'reason')),
      );
    } catch (_) {
      return (null, null);
    }
  }

  @override
  Future<void> rememberChoices(
    String? user,
    int branch,
    PaymentVoucherType type, {
    int? cash,
    int? reason,
  }) async {
    if (user == null || preferences == null) return;
    try {
      if (cash != null) {
        await preferences!.write<int>(
          _choice(user, branch, type, 'cash'),
          cash,
        );
      }
      if (reason != null) {
        await preferences!.write<int>(
          _choice(user, branch, type, 'reason'),
          reason,
        );
      }
    } catch (_) {
      // The voucher is already durable when writing these local defaults.
    }
  }

  @override
  Future<void> load({bool filters = false}) async {
    parties.clear();
    supplierParties.clear();
    customerParties.clear();
    final partyFields = filters
        ? 'id,name'
        : 'id,name,customer:customers(is_active),supplier:suppliers(is_active)';
    for (final r in await rows('parties', partyFields, {
      'order': 'name.asc,id.asc',
      if (!filters) 'is_active': 'eq.true',
    })) {
      final id = r['id'] as int;
      parties[id] = r['name'] as String;
      if (r['customer'] case {'is_active': true}) customerParties.add(id);
      if (r['supplier'] case {'is_active': true}) supplierParties.add(id);
    }
    if (filters) {
      for (final r in await rows('financial_accounts', 'id,name')) {
        accounts[r['id'] as int] = r['name'] as String;
      }
      return;
    }
    final sides = await api.post<Map<String, String>>(
      const AppEndpoint('/rest/v1/rpc/get_fx_side_policy'),
      data: const <String, dynamic>{},
      fromJson: (r) => r.cast<String, String>(),
    );
    policy.addAll(
      sides.when(
        success: (v) => v,
        failure: (e) => throw ExceptionMapper.map(e),
      ),
    );
    for (final key in [
      'PAYMENT_USD',
      'PAYMENT_LOCAL',
      'RECEIPT_USD',
      'RECEIPT_LOCAL',
    ]) {
      if (!['BUY', 'SELL', 'BOOK'].contains(policy[key]))
        throw const FormatException('Invalid payment side policy');
    }
    for (final r in await rows(
      'currencies',
      'id,code,is_base,decimal_places,rounding_increment,rounding_method',
    )) {
      final id = r['id'] as int;
      codes[id] = r['code'] as String;
      if (r['is_base'] == true) base = id;
      rounding[id] = MoneyRounding.fromCurrencyRow(
        decimalPlaces: r['decimal_places'] as int,
        roundingIncrement: r['rounding_increment'],
        roundingMethod: r['rounding_method'] as String,
      );
    }
    for (final r in await rows('payment_reasons', 'id,name,payment_type', {
      'applies_to': 'eq.PAYMENT',
      'is_active': 'eq.true',
      'order': 'name.asc,id.asc',
    })) {
      reasonTypes[r['id'] as int] = r['payment_type'] as String?;
      reasons[r['id'] as int] = r['name'] as String;
    }
  }

  @override
  Future<Map<int, List<Money>>> balancesForBranch(int branch) async {
    final all = <int, List<Money>>{};
    for (var page = 1; ; page++) {
      final result = await api.getPaginated<Map<String, dynamic>>(
        const AppEndpoint('/rest/v1/v_party_balances_by_branch'),
        queryParameters: {
          'select': 'party_id,currency_id,balance:balance::text',
          'branch_id': 'eq.$branch',
          'balance': 'neq.0',
          'order': 'party_id.asc,currency_id.asc',
        },
        parser: PaginatedParserPresets.supabase,
        fromJson: (row) => row,
        page: page,
        limit: 100,
      );
      switch (result) {
        case ApiFailure():
          return const {};
        case ApiSuccess(:final data):
          for (final row in data.items) {
            all
                .putIfAbsent(row['party_id'] as int, () => [])
                .add(Money.fromRaw(row['balance'], row['currency_id'] as int));
          }
          if (data.items.isEmpty ||
              (!data.hasNextPage &&
                  (data.totalIsExact || data.items.length < 100))) {
            return all;
          }
      }
    }
  }

  @override
  Future<List<(OpenPaymentDocument, Decimal)>> returns(
    int party,
    int branch,
    bool customer, {
    int? returnId,
    Money? amount,
  }) async {
    final targeted = !customer && returnId != null;
    if (targeted && (amount == null || !amount.isPositive)) return const [];
    final partyTable = customer ? 'customers' : 'suppliers';
    final original = customer ? 'sales' : 'purchase_invoices';
    final data = await rows(
      customer ? 'sales_returns' : 'purchase_returns',
      'id,return_number,return_date,currency_id,subtotal,$partyTable!inner(party_id),original:$original(exchange_rate)',
      {
        '$partyTable.party_id': 'eq.$party',
        'branch_id': 'eq.$branch',
        'status': targeted ? 'eq.DRAFT' : 'eq.POSTED',
        if (targeted) 'id': 'eq.$returnId',
        if (targeted) 'settlement_method': 'eq.CASH_REFUND',
        'refund_payment_id': 'is.null',
      },
    );
    return [
      for (final r in data)
        if (!targeted ||
            (r['id'] == returnId && r['currency_id'] == amount!.currencyId))
          (
            OpenPaymentDocument(
              id: r['id'],
              documentDate: DateTime.parse(r['return_date']),
              currencyId: r['currency_id'],
              remaining: targeted
                  ? amount!
                  : Money.fromRaw(r['subtotal'], r['currency_id']),
              documentKind: customer
                  ? PaymentAllocationDocumentKind.salesReturn
                  : PaymentAllocationDocumentKind.purchaseReturn,
              documentNumber: r['return_number'],
            ),
            r['currency_id'] == base
                ? Decimal.one
                : Decimal.parse('${r['original']['exchange_rate']}'),
          ),
    ];
  }
}
