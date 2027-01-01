import 'package:accounting_software/app/core/storage/pending_write.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'dart:async';

import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';

import '../domain/purchase_return.dart';
import '../domain/return_access.dart';
import '../domain/return_draft.dart';
import '../domain/return_query.dart';
import '../domain/purchase_return_repository.dart';

export '../domain/purchase_return_repository.dart'
    show ReturnSaveUnavailable, ReturnRefundConflict;

typedef ReturnRow = Map<String, dynamic>;

class ReturnRepository implements PurchaseReturnRepository, ReturnRecovery {
  const ReturnRepository(this.api, {this.writes});
  final PendingWrites? writes;
  final IApiClient api;
  static const _table = 'purchase_returns';
  static const _fields =
      'id,return_number,purchase_invoice_id,supplier_id,'
      'branch_id,warehouse_id,currency_id,return_date,updated_at,status,'
      'settlement_method,return_reason,notes,refund_payment_id,'
      'invoice:purchase_invoices(invoice_number),'
      'supplier:suppliers(company_name,party:parties(name)),'
      'currency:currencies(code),refund:payments(reference_number)';

  static AppEndpoint _endpoint(String table) => AppEndpoint('/rest/v1/$table');
  static String _ids(Iterable<int> ids) => 'in.(${ids.join(',')})';
  static Decimal _decimal(Object? value) => Decimal.parse(value.toString());
  static String? _supplier(Object? value) {
    if (value case {
      'company_name': final String name,
    } when name.trim().isNotEmpty)
      return name;
    if (value is! Map) return null;
    return (value['party'] as Map?)?['name'] as String?;
  }

  static PurchaseReturn _record(ReturnRow r) {
    final currency = r['currency_id'] as int;
    final status = ReturnStatus.decode(r['status'] as String);
    return PurchaseReturn(
      id: r['id'] as int,
      number: r['return_number'] as String,
      invoiceId: r['purchase_invoice_id'] as int,
      invoiceNumber: (r['invoice'] as Map?)?['invoice_number'] as String?,
      supplierId: r['supplier_id'] as int,
      supplier: _supplier(r['supplier']),
      branch: r['branch_id'] as int,
      warehouse: r['warehouse_id'] as int,
      currencyId: currency,
      currencyCode: (r['currency'] as Map?)?['code'] as String?,
      date: DateTime.parse(r['return_date'] as String),
      version: r['updated_at'] as String,
      status: status,
      settlement: ReturnSettlement.decode(r['settlement_method'] as String),
      amount: status == ReturnStatus.posted && r['subtotal'] != null
          ? Money.fromRaw(r['subtotal'], currency)
          : null,
      reason: r['return_reason'] as String?,
      notes: r['notes'] as String?,
      refundId: r['refund_payment_id'] as int?,
      refundNumber: (r['refund'] as Map?)?['reference_number'] as String?,
    );
  }

  Map<String, dynamic> parameters(
    ReturnQuery q,
    ReturnAccess access, {
    bool count = false,
  }) {
    final search = PostgrestValue.escapeLike(q.search.trim());
    final sort = q.sort == ReturnSort.date ? 'return_date' : 'return_number';
    return {
      'select': count
          ? 'id'
          : '$_fields${access.can(ReturnAccess.costs) ? ',subtotal:subtotal::text' : ''}',
      'branch_id': _ids(access.branches.map((v) => v.id)),
      'order': '$sort.${q.ascending ? 'asc' : 'desc'},id.asc',
      if (q.branch != null || q.start != null || q.end != null)
        'and':
            '(${[if (q.branch != null) 'branch_id.eq.${q.branch}', if (q.start case final start?) 'return_date.gte.${DateTime(start.year, start.month, start.day).toUtc().toIso8601String()}', if (q.end case final end?) 'return_date.lt.${DateTime(end.year, end.month, end.day + 1).toUtc().toIso8601String()}'].join(',')})',
      if (search.isNotEmpty) 'return_number': 'ilike."*$search*"',
      if (q.status != null) 'status': 'eq.${q.status!.code}',
      if (q.supplier != null) 'supplier_id': 'eq.${q.supplier}',
      if (q.settlement != null) 'settlement_method': 'eq.${q.settlement!.code}',
    };
  }

  @override
  Future<PaginatedResult<PurchaseReturn>> list(
    ReturnQuery q,
    ReturnAccess access, {
    Future<void>? cancelled,
  }) async {
    final token = cancelled == null ? null : CancelToken();
    if (cancelled != null) unawaited(cancelled.then((_) => token!.cancel()));
    if (!access.can(ReturnAccess.read)) throw const PermissionFailure();
    if (access.branches.isEmpty)
      return PaginatedResult(
        items: const [],
        totalCount: 0,
        currentPage: q.page,
        totalPages: 1,
      );
    return _unwrap(
      await api.getPaginated<PurchaseReturn>(
        _endpoint(_table),
        fromJson: _record,
        queryParameters: parameters(q, access),
        parser: PaginatedParserPresets.supabase,
        page: q.page,
        limit: q.pageSize,
        cancelToken: token,
      ),
    );
  }

  @override
  Future<int?> count(ReturnQuery q, ReturnAccess access) async {
    if (!access.can(ReturnAccess.read)) throw const PermissionFailure();
    if (access.branches.isEmpty) return 0;
    final page = _unwrap(
      await api.getPaginated<int>(
        _endpoint(_table),
        fromJson: (r) => r['id'] as int,
        queryParameters: parameters(q, access, count: true),
        parser: PaginatedParserPresets.supabase,
        page: 1,
        limit: 1,
      ),
    );
    return page.totalIsExact ? page.totalCount : null;
  }

  @override
  Future<PurchaseReturn> detail(int id, ReturnAccess access) async {
    if (!access.can(ReturnAccess.read) || access.branches.isEmpty)
      throw const PermissionFailure();
    final rows = await _rows(_table, {
      ...parameters(const ReturnQuery(), access),
      'id': 'eq.$id',
    });
    if (rows.length != 1) throw const NotFoundFailure();
    return _record(rows.single);
  }

  Future<List<ReturnRow>> _rows(
    String table,
    Map<String, dynamic> query,
  ) async => _unwrap(
    await api.get<List<ReturnRow>>(
      _endpoint(table),
      queryParameters: query,
      fromJsonList: (rows) => rows.cast<ReturnRow>(),
    ),
  );

  Future<List<ReturnRow>> _all(String table, Map<String, dynamic> query) async {
    final rows = <ReturnRow>[];
    const limit = 100;
    for (var page = 1; ; page++) {
      final result = _unwrap(
        await api.getPaginated<ReturnRow>(
          _endpoint(table),
          queryParameters: query,
          fromJson: (r) => r,
          parser: PaginatedParserPresets.supabase,
          page: page,
          limit: limit,
        ),
      );
      rows.addAll(result.items);
      if (result.items.isEmpty ||
          (!result.hasNextPage &&
              (result.totalIsExact || result.items.length < limit)))
        return rows;
    }
  }

  static T _unwrap<T>(ApiResult<T> result) => result.when(
    success: (data) => data,
    failure: (error) => throw ExceptionMapper.map(error),
  );

  @override
  Future<PaginatedResult<ReturnInvoiceOption>> invoiceOptions(
    ReturnAccess access, {
    int? warehouse,
    int? variant,
    String search = '',
    int page = 1,
  }) async {
    final branches = access.branches
        .where(
          (b) =>
              access.operates(b.id) &&
              (warehouse == null ||
                  access.warehouses(b.id).any((w) => w.id == warehouse)),
        )
        .map((b) => b.id);
    if (!access.can(ReturnAccess.invoiceRead) || branches.isEmpty) {
      return PaginatedResult(
        items: const [],
        totalCount: 0,
        currentPage: page,
        totalPages: 1,
      );
    }
    final term = PostgrestValue.escapeLike(search.trim());
    return ReturnRepository._unwrap(
      await api.getPaginated<ReturnInvoiceOption>(
        ReturnRepository._endpoint('purchase_invoices'),
        fromJson: _option,
        queryParameters: {
          'select':
              'id,invoice_number,branch_id,supplier:suppliers(company_name,party:parties(name))'
              '${variant == null ? '' : ',matching:purchase_invoice_items!inner()'}',
          'branch_id': ReturnRepository._ids(branches),
          'doc_status': 'eq.POSTED',
          if (variant != null) 'matching.variant_id': 'eq.$variant',
          if (term.isNotEmpty) 'invoice_number': 'ilike."*$term*"',
          'order': 'invoice_date.desc,id.desc',
        },
        parser: PaginatedParserPresets.supabase,
        page: page,
        limit: 25,
      ),
    );
  }

  ReturnInvoiceOption _option(ReturnRow row) => ReturnInvoiceOption(
    row['id'] as int,
    row['invoice_number'] as String? ?? '',
    ReturnRepository._supplier(row['supplier']),
    row['branch_id'] as int,
  );

  @override
  Future<ReturnInvoice> invoice(int id, ReturnAccess access) async {
    if (!access.can(ReturnAccess.invoiceRead) || !access.canWrite)
      throw const PermissionFailure();
    final ids = access.branches
        .where((b) => access.operates(b.id))
        .map((b) => b.id);
    if (ids.isEmpty) throw const PermissionFailure();
    final rows = await _rows('purchase_invoices', {
      'select':
          'id,invoice_number,supplier_id,branch_id,currency_id,invoice_date,'
          'discount:discount::text,currency:currencies(code),'
          'supplier:suppliers(company_name,party:parties(name))',
      'id': 'eq.$id',
      'branch_id': ReturnRepository._ids(ids),
      'doc_status': 'eq.POSTED',
    });
    if (rows.length != 1) throw const NotFoundFailure();
    final row = rows.single;
    final results = await Future.wait([
      _all('purchase_invoice_items', {
        'select':
            'id,variant_id,quantity:quantity::text,unit_cost:unit_cost::text,'
            'discount:discount::text,tax:tax_amount::text,variant:product_variants(sku,variant_name,product_id,product:products(name))',
        'purchase_invoice_id': 'eq.$id',
        'order': 'id.asc',
      }),
      _all('purchase_return_items', {
        'select':
            'id,purchase_invoice_item_id,quantity:quantity::text,'
            'header:purchase_returns!inner(status,purchase_invoice_id)',
        'header.purchase_invoice_id': 'eq.$id',
        'header.status': 'eq.POSTED',
        'order': 'id.asc',
      }),
    ]);
    final returned = <int, Decimal>{};
    for (final line in results[1]) {
      final item = line['purchase_invoice_item_id'] as int;
      returned[item] =
          (returned[item] ?? Decimal.zero) +
          ReturnRepository._decimal(line['quantity']);
    }
    return ReturnInvoice(
      option: _option(row),
      supplierId: row['supplier_id'] as int,
      currencyId: row['currency_id'] as int,
      currencyCode: (row['currency'] as Map)['code'] as String,
      date: DateTime.parse(row['invoice_date'] as String),
      discount: ReturnRepository._decimal(row['discount']),
      lines: [
        for (final line in results[0])
          _invoiceLine(line, returned[line['id']] ?? Decimal.zero),
      ],
    );
  }

  ReturnInvoiceLine _invoiceLine(ReturnRow row, Decimal returned) {
    final variant = row['variant'] as Map?;
    return ReturnInvoiceLine(
      id: row['id'] as int,
      variantId: row['variant_id'] as int,
      productId: variant?['product_id'] as int? ?? row['variant_id'] as int,
      product: (variant?['product'] as Map?)?['name'] as String?,
      variant:
          variant?['variant_name'] as String? ?? variant?['sku'] as String?,
      quantity: ReturnRepository._decimal(row['quantity']),
      returned: returned,
      cost: ReturnRepository._decimal(row['unit_cost']),
      tax: ReturnRepository._decimal(row['tax'] ?? '0'),
      discount: ReturnRepository._decimal(row['discount']),
    );
  }

  @override
  Future<List<ReturnLine>> lines(
    PurchaseReturn record,
    ReturnAccess access,
  ) async {
    if (!access.can(ReturnAccess.read) ||
        !access.branches.any((b) => b.id == record.branch)) {
      throw const PermissionFailure();
    }
    final costs = access.can(ReturnAccess.costs);
    final rows = await _all('purchase_return_items', {
      'select':
          'id,purchase_invoice_item_id,variant_id,quantity:quantity::text,'
          'variant:product_variants(variant_name,sku,product_id,product:products(name))'
          '${costs ? ',unit_cost:unit_cost::text,total_cost:total_cost::text' : ''}',
      'purchase_return_id': 'eq.${record.id}',
      'order': 'id.asc',
    });
    return rows
        .map((row) {
          final variant = row['variant'] as Map?;
          return ReturnLine(
            row['purchase_invoice_item_id'] as int,
            row['variant_id'] as int,
            variant?['variant_name'] as String? ?? variant?['sku'] as String?,
            ReturnRepository._decimal(row['quantity']),
            costs ? Money.fromRaw(row['unit_cost'], record.currencyId) : null,
            productId: variant?['product_id'] as int?,
            product: (variant?['product'] as Map?)?['name'] as String?,
            lineValue: costs && row['total_cost'] != null
                ? Money.fromRaw(row['total_cost'], record.currencyId)
                : null,
          );
        })
        .toList(growable: false);
  }

  @override
  Future<List<PurchaseReturn>> forInvoice(
    int invoice,
    ReturnAccess access,
  ) async {
    if (!access.can(ReturnAccess.read) || access.branches.isEmpty) return [];
    final rows = await _all('purchase_returns', {
      ...parameters(const ReturnQuery(), access),
      'purchase_invoice_id': 'eq.$invoice',
    });
    return rows.map(ReturnRepository._record).toList();
  }

  @override
  Future<Map<int, Decimal>> stock(
    ReturnInvoice invoice,
    int warehouse,
    ReturnAccess access,
  ) async {
    if (!access.can(ReturnAccess.stockRead)) throw const PermissionFailure();
    if (!access
        .warehouses(invoice.option.branch)
        .any((w) => w.id == warehouse)) {
      throw const PermissionFailure();
    }
    final variants = invoice.lines.map((l) => l.variantId).toSet();
    final balances = <int, Decimal>{};
    const batchSize = 100;
    final ids = variants.toList();
    for (var start = 0; start < ids.length; start += batchSize) {
      final rows = await _all('v_stock_available', {
        'select': 'variant_id,quantity:quantity_available::text',
        'warehouse_id': 'eq.$warehouse',
        'variant_id': ReturnRepository._ids(ids.skip(start).take(batchSize)),
        'order': 'variant_id.asc',
      });
      for (final row in rows) {
        balances[row['variant_id'] as int] = ReturnRepository._decimal(
          row['quantity'],
        );
      }
    }
    return balances;
  }

  void _guardDraft(PurchaseReturn record, ReturnAccess access) {
    if (record.status != ReturnStatus.draft ||
        !access
            .warehouses(record.branch)
            .any((w) => w.id == record.warehouse)) {
      throw const PermissionFailure();
    }
  }

  @override
  Future<int?> findRequest(
    String request,
    int branch,
    ReturnAccess access,
  ) async {
    if (!access.operates(branch)) throw const PermissionFailure();
    final recovered = _unwrap(await api.post<List<ReturnRow>>(
      _endpoint('rpc/recover_purchase_return_drafts'),
      data: {'p_branch_id': branch, 'p_request_id': request, 'p_limit': 1},
      fromJsonList: (rows) => rows.cast<ReturnRow>(),
    ));
    if (recovered.isNotEmpty) {
      final match = recovered.single;
      if (match['request_id'] != request ||
          !access.warehouses(branch).any((w) => w.id == match['warehouse_id'])) {
        throw const PermissionFailure();
      }
      return match['id'] as int;
    }
    // A final document is no longer returned by the draft-only RPC.
    final rows = await _rows(_table, {
      'select': 'id,status',
      'created_by': 'eq.${access.snapshot!.userId}',
      'branch_id': 'eq.$branch',
      'draft_request_id': 'eq.$request',
    });
    if (rows.any((row) => row['status'] == 'DRAFT')) throw const PermissionFailure();
    return rows.isEmpty ? null : rows.single['id'] as int;
  }

  String _slot(ReturnInvoice invoice) => 'return.${invoice.option.branch}.${invoice.option.id}';

  @override
  Future<void> acknowledgeReturn(ReturnInvoice invoice, String request) async {
    final ledger = writes;
    if (ledger == null) return;
    final slot = _slot(invoice);
    final old = await ledger.read(slot);
    if (old == null || old['id'] != request) return;
    await ledger.run<void>(slot, old['body'] as ReturnRow, (op) async {
      if (op.id != request) throw const ValidationFailure();
    }, requestId: request);
  }

  @override
  Future<(ReturnDraft, int?)?> pendingReturn(ReturnInvoice invoice, ReturnAccess access) async {
    final ledger = writes;
    if (ledger == null || !access.operates(invoice.option.branch)) return null;
    final slot = _slot(invoice);
    final row = await ledger.read(slot);
    if (row == null) return null;
    final body = row['body'] as ReturnRow;
    final header = body['p_header'] as ReturnRow;
    final id = row['id'] as String;
    if (!access.warehouses(invoice.option.branch).any((w) => w.id == header['warehouse_id'])) {
      throw const PermissionFailure();
    }
    final draft = ReturnDraft(
      date: DateTime.parse(header['return_date'] as String), requestId: id,
      warehouse: header['warehouse_id'] as int, reason: header['return_reason'] as String,
      notes: header['notes'] as String,
      settlement: ReturnSettlement.values.firstWhere((s) => s.code == header['settlement_method']),
      quantities: {for (final item in (body['p_items'] as List).cast<ReturnRow>())
        item['purchase_invoice_item_id'] as int: item['quantity'] as String},
    );
    final found = await findRequest(id, invoice.option.branch, access);
    return (draft, found);
  }

  Future<ReturnRow> _draftRpc(
    String rpc,
    PurchaseReturn record,
    ReturnAccess access,
  ) async {
    _guardDraft(record, access);
    final row = _unwrap(
      await api.post<ReturnRow>(
        _endpoint('rpc/$rpc'),
        data: {'p_return_id': record.id},
        fromJson: (row) => row,
      ),
    );
    if (row['return_id'] != record.id) throw const ValidationFailure();
    return row;
  }

  @override
  Future<ReturnQuote> quote(PurchaseReturn record, ReturnAccess access) async {
    final row = await _draftRpc('purchase_return_quote', record, access);
    if (row['currency_id'] != record.currencyId)
      throw const ValidationFailure();
    Money amount(String key) => Money.fromRaw(row[key], record.currencyId);
    return (net: amount('net'), tax: amount('tax'), total: amount('total'));
  }

  @override
  Future<bool> availableForPost(
    PurchaseReturn record,
    ReturnAccess access,
  ) async {
    _guardDraft(record, access);
    return _unwrap(
      await api.post<bool>(
        _endpoint('rpc/purchase_return_stock_available'),
        data: {'p_return_id': record.id},
      ),
    );
  }

  @override
  Future<ReturnRefund> reserve(
    PurchaseReturn record,
    ReturnAccess access,
  ) async {
    if (!access.canRefund(record.branch) ||
        record.settlement != ReturnSettlement.cashRefund)
      throw const PermissionFailure();
    final row = await _draftRpc(
      'get_or_create_purchase_return_refund_draft',
      record,
      access,
    );
    final id = row['payment_id'];
    if (id is! int ||
        id <= 0 ||
        !const {'POSTED', 'DRAFT'}.contains(row['status']))
      throw const ReturnRefundConflict();
    return ReturnRefund(id, null, posted: row['status'] == 'POSTED');
  }

  @override
  Future<ReturnRefund?> refund(
    PurchaseReturn record,
    ReturnAccess access,
  ) async {
    if (!access.canRefund(record.branch)) throw const PermissionFailure();
    final rows = await _all('payment_allocations', {
      'select':
          'id,payment_id,debt_currency_id,settled_amount:settled_amount::text,'
          'payment:payments!payment_allocations_payment_id_fkey!inner(reference_number,status,branch_id,payment_type)',
      'purchase_return_id': 'eq.${record.id}',
      'allocation_type': 'eq.REFUND',
      'payment.branch_id': 'eq.${record.branch}',
      'payment.payment_type': 'eq.REFUND',
      'payment.status': 'in.(DRAFT,POSTED,REVERSED)',
      'payment.reversal_of_payment_id': 'is.null',
      'order': 'id.asc',
    });
    final unique = <int, ReturnRefund>{};
    for (final row in rows) {
      final id = row['payment_id'] as int;
      final payment = row['payment'] as Map;
      if (payment['status'] == 'REVERSED') throw const ReturnRefundConflict();
      unique[id] = ReturnRefund(
        id,
        payment['reference_number'] as String?,
        posted: payment['status'] == 'POSTED',
      );
    }
    if (unique.length > 1 ||
        (record.refundId != null && unique[record.refundId]?.posted != true)) {
      throw const ReturnRefundConflict();
    }
    return unique.values.firstOrNull;
  }

  @override
  Future<int> save(
    ReturnDraft draft,
    ReturnInvoice invoice,
    ReturnAccess access, {
    PurchaseReturn? record,
  }) async {
    if (!access
        .warehouses(invoice.option.branch)
        .any((w) => w.id == draft.warehouse)) {
      throw const PermissionFailure();
    }
    if (!draft.validFor(invoice)) throw const ValidationFailure();
    final header = <String, dynamic>{
        if (record == null) 'request_id': draft.requestId,
        if (record != null) 'updated_at': record.version,
        'purchase_invoice_id': invoice.option.id,
        'warehouse_id': draft.warehouse,
        'return_date': draft.date.toUtc().toIso8601String(),
        'return_reason': draft.reason.trim(),
        'notes': draft.notes.trim(),
        'settlement_method': draft.settlement.code,
      };
    final items = <ReturnRow>[
        for (final e in draft.parsed!.entries)
          {'purchase_invoice_item_id': e.key, 'quantity': e.value.toString()},
      ];
    final ledger = writes;
    if (record != null || ledger == null) {
      return (await _save(record?.id, header, items))['id'] as int;
    }
    final body = {'p_header': header, 'p_items': items};
    try {
      return await ledger.run(_slot(invoice), body, (op) async {
        if (op.resuming) {
          final id = await findRequest(op.id, invoice.option.branch, access);
          if (id != null) return id;
        }
        if (!op.matches(body) || op.id != draft.requestId) throw const ValidationFailure();
        op.ensureCurrent();
        final result = await _save(null, header, items, rawFailure: true);
        return result['id'] as int;
      }, requestId: draft.requestId, retainUntilRead: true);
    } on AppException catch (e) {
      if (e is ApiException && e.errorCode == 'PGRST202') throw const ReturnSaveUnavailable();
      throw ExceptionMapper.map(e);
    }
  }

  @override
  Future<void> checkRefundService(
    PurchaseReturn record,
    ReturnAccess access,
  ) async {
    if (!access.canRefund(record.branch)) throw const PermissionFailure();
    await _save(record.id, {
      'check_refund_service': true,
      'updated_at': record.version,
    }, const []);
  }

  @override
  Future<void> link(
    PurchaseReturn record,
    ReturnRefund refund,
    ReturnAccess access,
  ) async {
    if (!access.canRefund(record.branch) ||
        !refund.posted ||
        !access
            .warehouses(record.branch)
            .any((w) => w.id == record.warehouse)) {
      throw const PermissionFailure();
    }
    await _save(record.id, {'refund_payment_id': refund.id}, const []);
  }

  Future<ReturnRow> _save(
    int? id,
    ReturnRow header,
    List<ReturnRow> items, {bool rawFailure = false}
  ) async {
    final result = await api.post<ReturnRow>(
      ReturnRepository._endpoint('rpc/save_purchase_return_draft'),
      data: {'p_return_id': id, 'p_header': header, 'p_items': items},
      fromJson: (row) => row,
    );
    return result.when(
      success: (data) => data,
      failure: (error) {
        if (rawFailure) throw error;
        if (error is ApiException && error.errorCode == 'PGRST202')
          throw const ReturnSaveUnavailable();
        throw ExceptionMapper.map(error);
      },
    );
  }

  @override
  Future<void> post(PurchaseReturn record, ReturnAccess access) async {
    if (!access.warehouses(record.branch).any((w) => w.id == record.warehouse))
      throw const PermissionFailure();
    ReturnRepository._unwrap(
      await api.post<dynamic>(
        ReturnRepository._endpoint('rpc/post_purchase_return'),
        data: {'p_return_id': record.id},
      ),
    );
  }
}
