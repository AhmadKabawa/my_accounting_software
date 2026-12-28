import '../../../shared/data/advance_application_request.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/finance/payments/data/datasources/payment_vouchers_remote_data_source.dart';
import 'package:accounting_software/app/features/finance/payments/data/models/payment_voucher_model.dart';
import 'package:accounting_software/app/features/finance/payments/data/payment_vouchers_endpoint.dart';
import 'package:accounting_software/app/features/finance/payments/domain/advance_application_draft.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_reference_data.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_draft.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_list_query.dart';

class PaymentVouchersRemoteDataSourceImpl
    implements PaymentVouchersRemoteDataSource {
  const PaymentVouchersRemoteDataSourceImpl(this._api);
  final IApiClient _api;
  @override
  Future<ApiResult<PaginatedResult<PaymentVoucherModel>>> getVouchers(
    PaymentVoucherListQuery q,
  ) {
    final search = q.search.trim();
    final term = PostgrestValue.escapeLike(search);
    final number = int.tryParse(
      search.replaceFirst(RegExp('^PAY-', caseSensitive: false), ''),
    );
    final select = [
      PaymentVouchersEndpoint.listSelect,
      if (q.financialAccountId != null)
        'matched:payment_lines!inner(financial_account_id)',
      if (term.isNotEmpty) 'party_search:parties()',
    ].join(',');
    return _api.getPaginated(
      PaymentVouchersEndpoint.vouchers,
      fromJson: PaymentVoucherModel.fromJson,
      page: q.page,
      limit: q.pageSize,
      parser: PaginatedParserPresets.supabase,
      queryParameters: {
        'select': select,
        'order': paymentVoucherOrder(q),
        if (term.isNotEmpty) 'party_search.name': 'ilike."*$term*"',
        if (term.isNotEmpty)
          'or':
              '(${['reference_number.ilike."*$term*"', 'party_search.not.is.null', if (number != null && number > 0) 'id.eq.$number'].join(',')})',
        if (q.partyId != null) 'party_id': 'eq.${q.partyId}',
        if (q.branchId != null) 'branch_id': 'eq.${q.branchId}',
        if (q.financialAccountId != null)
          'matched.financial_account_id': 'eq.${q.financialAccountId}',
        if (q.dateFrom != null && q.dateTo != null)
          'and':
              '(payment_date.gte.${_date(q.dateFrom!)},payment_date.lte.${_date(q.dateTo!)})',
        if (q.dateFrom != null && q.dateTo == null)
          'payment_date': 'gte.${_date(q.dateFrom!)}',
        if (q.dateTo != null && q.dateFrom == null)
          'payment_date': 'lte.${_date(q.dateTo!)}',
        ..._typeFilter(q.type),
        ..._statusFilter(q.status),
      },
    );
  }

  @override
  Future<ApiResult<PaymentVoucherModel>> getVoucher(int id) => _api.get(
    PaymentVouchersEndpoint.vouchers,
    queryParameters: {
      ..._typeFilter(PaymentVoucherTypeFilter.all),
      'select': PaymentVouchersEndpoint.detailSelect,
      'id': 'eq.$id',
      'limit': '1',
    },
    fromJsonList: (rows) => PostgrestValue.single(
      rows,
      PaymentVoucherModel.fromJson,
      what: 'payment voucher',
    ),
  );
  @override
  Future<ApiResult<List<OpenPaymentDocument>>> getOpenDocuments({
    required int partyId,
    required int branchId,
    int? currencyId,
  }) => _api.get(
    PaymentVouchersEndpoint.openDocuments,
    queryParameters: {
      'select':
          'doc_type,doc_id,doc_number,branch_id,party_id,party_name,currency_id,doc_date,due_date,remaining_amount,days_overdue',
      'party_id': 'eq.$partyId',
      'branch_id': 'eq.$branchId',
      'remaining_amount': 'gt.0',
      if (currencyId != null) 'currency_id': 'eq.$currencyId',
      'order': 'due_date.asc.nullslast,doc_date.asc,doc_id.asc',
    },
    fromJsonList: (rows) => [for (final r in rows) _openDocument(r)],
  );
  @override
  Future<ApiResult<List<FinancialAccountOption>>> getFinancialAccounts(
    int branchId,
  ) => _api.get(
    PaymentVouchersEndpoint.financialAccounts,
    queryParameters: {
      'select': 'id,name,type,currency_id,branch_id,gl_account_id,is_active',
      'is_active': 'eq.true',
      'or': '(branch_id.is.null,branch_id.eq.$branchId)',
      'order': 'name.asc',
    },
    fromJsonList: (rows) => [
      for (final r in rows)
        FinancialAccountOption(
          id: _requiredInt(r['id'], 'financial account id'),
          name: '${r['name']}',
          type: '${r['type']}',
          currencyId: _requiredInt(
            r['currency_id'],
            'financial account currency',
          ),
          branchId: _int(r['branch_id']),
          glAccountId: _int(r['gl_account_id']),
          isActive: r['is_active'] == true,
        ),
    ],
  );
  @override
  Future<ApiResult<List<PartyBalance>>> getPartyBalances(
    int partyId, {
    int? branchId,
  }) => _api.get(
    branchId == null
        ? PaymentVouchersEndpoint.partyBalances
        : PaymentVouchersEndpoint.branchPartyBalances,
    queryParameters: {
      'select':
          'party_id,party_name,party_type,currency_id,currency_code,total_debit,total_credit,balance,last_entry_date',
      'party_id': 'eq.$partyId',
      if (branchId != null) 'branch_id': 'eq.$branchId',
      'order': 'currency_id.asc',
    },
    fromJsonList: (rows) => [for (final r in rows) _partyBalance(r)],
  );
  @override
  Future<ApiResult<MoneyRounding>> getCurrencyRounding(int currencyId) =>
      _api.get(
        PaymentVouchersEndpoint.currencies,
        queryParameters: {
          'select': 'decimal_places,rounding_increment,rounding_method',
          'id': 'eq.$currencyId',
          'limit': '1',
        },
        fromJsonList: (rows) => PostgrestValue.single(
          rows,
          (r) => MoneyRounding.fromCurrencyRow(
            decimalPlaces: _requiredInt(r['decimal_places'], 'decimal places'),
            roundingIncrement: r['rounding_increment'],
            roundingMethod: '${r['rounding_method']}',
          ),
          what: 'currency rounding',
        ),
      );
  @override
  Future<ApiResult<PaymentExchangeRate>> getLatestApprovedRate({
    required int fromCurrencyId,
    required int toCurrencyId,
    required int branchId,
    String side = "SELL",
    required DateTime onDate,
  }) {
    if (fromCurrencyId == toCurrencyId) {
      return Future.value(
        ApiSuccess(
          PaymentExchangeRate(
            fromCurrencyId: fromCurrencyId,
            toCurrencyId: toCurrencyId,
            rate: Decimal.one,
            source: 'same_currency',
            rateDate: onDate,
          ),
        ),
      );
    }
    return _api.post(
      PaymentVouchersEndpoint.fxRate,
      data: {
        'p_side': side,
        'p_currency_id': fromCurrencyId,
        'p_at': onDate.toUtc().toIso8601String(),
        'p_branch_id': branchId,
      },
      fromJson: (row) {
        final rate = Decimal.parse('${row['quote']}');
        if (rate <= Decimal.zero) {
          throw const FormatException('Invalid approved payment FX rate');
        }
        final serverBaseId = int.tryParse(
          row['base_currency_id']?.toString() ?? '',
        );
        if (serverBaseId != toCurrencyId) {
          throw const FormatException(
            'Payment FX quote base currency mismatch',
          );
        }
        final rawRateDate = row['rate_date'];
        final rateId = int.tryParse(row['rate_id']?.toString() ?? '');
        if (rawRateDate == null || rateId == null) {
          throw const FormatException(
            'Missing approved payment FX quote metadata',
          );
        }
        return PaymentExchangeRate(
          fromCurrencyId: fromCurrencyId,
          toCurrencyId: toCurrencyId,
          rate: rate,
          source: row['source'] as String? ?? 'unknown',
          rateDate: DateTime.parse('$rawRateDate'),
          rateId: rateId,
          isStale: row['is_stale'] as bool? ?? false,
          maxAgeHours: row['max_age_hours'] == null
              ? null
              : Decimal.parse('${row['max_age_hours']}'),
          maxDeviationPercent: row['max_deviation_percent'] == null
              ? null
              : Decimal.parse('${row['max_deviation_percent']}'),
        );
      },
    );
  }

  @override
  Future<ApiResult<PaymentVoucherModel>> createDraft(
    PaymentVoucherDraft d,
  ) async {
    d.validate();
    final h = await _api.post<int>(
      PaymentVouchersEndpoint.vouchers,
      data: _header(d),
      options: Options(headers: {'Prefer': 'return=representation'}),
      fromJsonList: (rows) => PostgrestValue.single(
        rows,
        (r) => _requiredInt(r['id'], 'payment id'),
        what: 'payment voucher',
      ),
    );
    if (h case ApiFailure<int>(:final exception))
      return ApiFailure<PaymentVoucherModel>(exception);
    final id = (h as ApiSuccess<int>).data;
    final lineIds = await _insertLines(id, d);
    if (lineIds case ApiFailure<List<int>>(:final exception)) {
      await _deleteHeader(id);
      return ApiFailure<PaymentVoucherModel>(exception);
    }
    final ids = (lineIds as ApiSuccess<List<int>>).data;
    final alloc = await _insertAllocations(id, d, ids);
    if (alloc case ApiFailure<Unit>(:final exception)) {
      await _deleteHeader(id);
      return ApiFailure<PaymentVoucherModel>(exception);
    }
    final read = await getVoucher(id);
    if (read is ApiFailure<PaymentVoucherModel>) await _deleteHeader(id);
    return read;
  }

  @override
  Future<ApiResult<PaymentVoucherModel>> updateDraft(
    int id,
    PaymentVoucherDraft d,
  ) async {
    d.validate();
    final h = await _api.patch<int>(
      PaymentVouchersEndpoint.vouchers,
      queryParameters: {'id': 'eq.$id', 'status': 'eq.DRAFT'},
      data: _header(d),
      options: Options(headers: {'Prefer': 'return=representation'}),
      fromJsonList: (rows) => PostgrestValue.single(
        rows,
        (r) => _requiredInt(r['id'], 'payment id'),
        what: 'payment voucher',
      ),
    );
    if (h case ApiFailure<int>(:final exception))
      return ApiFailure<PaymentVoucherModel>(exception);
    final oldA = await _api.delete(
      PaymentVouchersEndpoint.allocations,
      queryParameters: {'payment_id': 'eq.$id'},
    );
    if (oldA case ApiFailure<Unit>(:final exception))
      return ApiFailure<PaymentVoucherModel>(exception);
    final oldL = await _api.delete(
      PaymentVouchersEndpoint.lines,
      queryParameters: {'payment_id': 'eq.$id'},
    );
    if (oldL case ApiFailure<Unit>(:final exception))
      return ApiFailure<PaymentVoucherModel>(exception);
    final lineIds = await _insertLines(id, d);
    if (lineIds case ApiFailure<List<int>>(:final exception))
      return ApiFailure<PaymentVoucherModel>(exception);
    final ids = (lineIds as ApiSuccess<List<int>>).data;
    final alloc = await _insertAllocations(id, d, ids);
    if (alloc case ApiFailure<Unit>(:final exception))
      return ApiFailure<PaymentVoucherModel>(exception);
    return getVoucher(id);
  }

  @override
  Future<ApiResult<Unit>> deleteDraft(int id) => _api.delete(
    PaymentVouchersEndpoint.vouchers,
    queryParameters: {'id': 'eq.$id', 'status': 'eq.DRAFT'},
  );
  @override
  Future<ApiResult<Map<String, dynamic>>> postPayment(int id) => _api.post(
    PaymentVouchersEndpoint.postPayment,
    data: {'p_payment_id': id},
    fromJson: (j) => j,
  );
  @override
  Future<ApiResult<Map<String, dynamic>>> reversePayment(
    int id,
    String reason,
  ) {
    if (reason.trim().isEmpty)
      return Future.value(
        ApiFailure<Map<String, dynamic>>(
          ValidationException(message: 'reversal reason is required'),
        ),
      );
    return _api.post(
      PaymentVouchersEndpoint.reversePayment,
      data: {'p_payment_id': id, 'p_reason': reason.trim()},
      fromJson: (j) => j,
    );
  }

  @override
  Future<ApiResult<Map<String, dynamic>>> applyAdvance(
    AdvanceApplicationDraft d,
  ) {
    d.validate();
    return _api.post(
      AdvanceApplicationRequest.endpoint,
      data: AdvanceApplicationRequest.payload(
        partyId: d.partyId,
        currencyId: d.currencyId,
        date: d.date,
        allocations: d.allocations.map(
          (allocation) => (
            id: allocation.documentId,
            sale: allocation.documentKind == PaymentAllocationDocumentKind.sale,
            amount: allocation.amount,
          ),
        ),
      ),
      fromJson: (j) => j,
    );
  }

  Future<ApiResult<List<int>>> _insertLines(int id, PaymentVoucherDraft d) =>
      _api.post<List<int>>(
        PaymentVouchersEndpoint.lines,
        data: [
          for (final l in d.lines)
            {
              'payment_id': id,
              'financial_account_id': l.financialAccountId,
              'currency_id': l.currencyId,
              'amount': l.amount.toPlainString(),
              'direction': _direction(l.direction),
              'line_type': _lineType(l.lineType),
              'payment_method': _method(l.method),
              'exchange_rate': l.exchangeRate?.toString(),
              'reference_number': PostgrestValue.nullableTrim(
                l.referenceNumber,
              ),
              'notes': PostgrestValue.nullableTrim(l.notes),
            },
        ],
        options: Options(headers: {'Prefer': 'return=representation'}),
        fromJsonList: (rows) => [
          for (final r in rows)
            _requiredInt((r as Map<String, dynamic>)['id'], 'payment line id'),
        ],
      );
  Future<ApiResult<Unit>> _insertAllocations(
    int id,
    PaymentVoucherDraft d,
    List<int> lineIds,
  ) {
    if (d.allocations.isEmpty) return Future.value(const ApiSuccess(unit));
    return _api.post<Unit>(
      PaymentVouchersEndpoint.allocations,
      data: [
        for (final a in d.allocations) _allocationPayload(id, d, a, lineIds),
      ],
      options: Options(headers: {'Prefer': 'return=minimal'}),
      fromJson: (_) => unit,
    );
  }

  Map<String, Object?> _header(PaymentVoucherDraft d) => {
    'party_id': d.partyId,
    'reason_id': d.reasonId,
    'branch_id': d.branchId,
    'payment_type': _type(d.type),
    'payment_context': _context(d.context),
    'status': 'DRAFT',
    'payment_date': d.paymentDate.toUtc().toIso8601String(),
    'reference_number': PostgrestValue.nullableTrim(d.referenceNumber),
    'notes': PostgrestValue.nullableTrim(d.notes),
  };
  Map<String, Object?> _allocationPayload(
    int id,
    PaymentVoucherDraft d,
    PaymentVoucherAllocationDraft a,
    List<int> ids,
  ) {
    final doc = switch (a.documentKind) {
      PaymentAllocationDocumentKind.purchaseInvoice => {
        'purchase_invoice_id': a.documentId,
      },
      PaymentAllocationDocumentKind.sale => {'sale_id': a.documentId},
      PaymentAllocationDocumentKind.purchaseReturn => {
        'purchase_return_id': a.documentId,
      },
      PaymentAllocationDocumentKind.salesReturn => {
        'sales_return_id': a.documentId,
      },
      null => const <String, Object?>{},
    };
    return {
      'payment_id': id,
      'payment_line_id': ids[a.paymentLineIndex],
      'party_id': d.partyId,
      'debt_currency_id': a.debtCurrencyId,
      'source_currency_id': a.sourceCurrencyId,
      'settled_amount': a.settledAmount.toPlainString(),
      'source_amount': a.sourceAmount.toPlainString(),
      'exchange_rate': a.exchangeRate?.toString(),
      'allocation_type': _allocationType(a.kind),
      // PostgREST bulk inserts require identical keys for debt and advance.
      'purchase_invoice_id': doc['purchase_invoice_id'],
      'purchase_return_id': doc['purchase_return_id'],
      'sale_id': doc['sale_id'],
      'sales_return_id': doc['sales_return_id'],
    };
  }

  Future<void> _deleteHeader(int id) async {
    await _api.delete(
      PaymentVouchersEndpoint.vouchers,
      queryParameters: {'id': 'eq.$id', 'status': 'eq.DRAFT'},
    );
  }

  static OpenPaymentDocument _openDocument(Map<String, dynamic> r) {
    final kind = switch ('${r['doc_type']}') {
      'PURCHASE' => PaymentAllocationDocumentKind.purchaseInvoice,
      'SALE' => PaymentAllocationDocumentKind.sale,
      _ => throw FormatException(
        'Unsupported open document type: ${r['doc_type']}',
      ),
    };
    final id = _requiredInt(r['doc_id'], 'open document id'),
        currency = _requiredInt(r['currency_id'], 'open document currency');
    return OpenPaymentDocument(
      id: id,
      documentDate: DateTime.parse('${r['doc_date']}'),
      currencyId: currency,
      remaining: Money.fromRaw(r['remaining_amount'], currency),
      documentKind: kind,
      documentNumber: r['doc_number'] as String?,
      partyName: r['party_name'] as String?,
      dueDate: DateTime.tryParse('${r['due_date'] ?? ''}'),
      daysOverdue: _int(r['days_overdue']) ?? 0,
      branchId: _int(r['branch_id']),
      partyId: _int(r['party_id']),
    );
  }

  static PartyBalance _partyBalance(Map<String, dynamic> r) {
    final id = _requiredInt(r['party_id'], 'party id'),
        currency = _requiredInt(r['currency_id'], 'party currency');
    return PartyBalance(
      partyId: id,
      partyName: '${r['party_name']}',
      partyType: '${r['party_type']}',
      currencyId: currency,
      currencyCode: '${r['currency_code']}',
      totalDebit: Money.fromRaw(r['total_debit'], currency),
      totalCredit: Money.fromRaw(r['total_credit'], currency),
      balance: Money.fromRaw(r['balance'], currency),
      lastEntryDate: DateTime.tryParse('${r['last_entry_date'] ?? ''}'),
    );
  }

  Map<String, String> _typeFilter(PaymentVoucherTypeFilter t) => switch (t) {
    PaymentVoucherTypeFilter.all => const {
      'payment_type': 'in.(SUPPLIER_PAYMENT,CUSTOMER_RECEIPT,REFUND,OWNER_WITHDRAWAL,OWNER_CONTRIBUTION)',
    },
    PaymentVoucherTypeFilter.supplierPayment => const {
      'payment_type': 'eq.SUPPLIER_PAYMENT',
    },
    PaymentVoucherTypeFilter.customerReceipt => const {
      'payment_type': 'eq.CUSTOMER_RECEIPT',
    },
    PaymentVoucherTypeFilter.refund => const {'payment_type': 'eq.REFUND'},
    PaymentVoucherTypeFilter.ownerWithdrawal => const {'payment_type': 'eq.OWNER_WITHDRAWAL'},
    PaymentVoucherTypeFilter.ownerContribution => const {'payment_type': 'eq.OWNER_CONTRIBUTION'},
  };
  Map<String, String> _statusFilter(PaymentVoucherStatusFilter s) =>
      switch (s) {
        PaymentVoucherStatusFilter.all => const {},
        PaymentVoucherStatusFilter.draft => const {'status': 'eq.DRAFT'},
        PaymentVoucherStatusFilter.posted => const {'status': 'eq.POSTED'},
        PaymentVoucherStatusFilter.reversed => const {'status': 'eq.REVERSED'},
        PaymentVoucherStatusFilter.cancelled => const {
          'status': 'eq.CANCELLED',
        },
      };
  static String _type(PaymentVoucherType t) => switch (t) {
    PaymentVoucherType.supplierPayment => 'SUPPLIER_PAYMENT',
    PaymentVoucherType.customerReceipt => 'CUSTOMER_RECEIPT',
    PaymentVoucherType.refund => 'REFUND',
    PaymentVoucherType.ownerWithdrawal => 'OWNER_WITHDRAWAL',
    PaymentVoucherType.ownerContribution => 'OWNER_CONTRIBUTION',
  };
  static String _context(PaymentVoucherContext c) => switch (c) {
    PaymentVoucherContext.regularPayment => 'REGULAR_PAYMENT',
    PaymentVoucherContext.advancePayment => 'ADVANCE_PAYMENT',
    PaymentVoucherContext.onPurchaseReceipt => 'ON_PURCHASE_RECEIPT',
    PaymentVoucherContext.saleReceipt => 'SALE_RECEIPT',
  };
  static String _direction(PaymentLineDirection d) =>
      d == PaymentLineDirection.incoming ? 'IN' : 'OUT';
  static String _lineType(PaymentLineType t) => switch (t) {
    PaymentLineType.payment => 'PAYMENT',
    PaymentLineType.changeGiven => 'CHANGE_GIVEN',
    PaymentLineType.customerRefund => 'CUSTOMER_REFUND',
    PaymentLineType.supplierRefund => 'SUPPLIER_REFUND',
  };
  static String _method(PaymentMethod m) => switch (m) {
    PaymentMethod.cash => 'CASH',
    PaymentMethod.card => 'CARD',
    PaymentMethod.bankTransfer => 'BANK_TRANSFER',
    PaymentMethod.cheque => 'CHEQUE',
    PaymentMethod.eWallet => 'E_WALLET',
  };
  static String _allocationType(PaymentAllocationKind k) => switch (k) {
    PaymentAllocationKind.debt => 'DEBT',
    PaymentAllocationKind.advance => 'ADVANCE',
    PaymentAllocationKind.refund => 'REFUND',
    PaymentAllocationKind.advanceApplication => 'ADVANCE_APPLICATION',
  };
  static int _requiredInt(Object? v, String l) {
    final x = v is int ? v : int.tryParse('$v');
    if (x == null) throw FormatException('Missing $l');
    return x;
  }

  static int? _int(Object? v) => v == null
      ? null
      : v is int
      ? v
      : int.tryParse('$v');
  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

String paymentVoucherOrder(PaymentVoucherListQuery query) {
  final column = switch (query.sort) {
    PaymentVoucherSort.date => 'payment_date',
    PaymentVoucherSort.reference => 'reference_number',
    PaymentVoucherSort.status => 'status',
    PaymentVoucherSort.type => 'payment_type',
  };
  final direction = query.ascending ? 'asc' : 'desc';
  final nulls = query.sort == PaymentVoucherSort.reference ? '.nullslast' : '';
  return '$column.$direction$nulls,id.desc';
}
