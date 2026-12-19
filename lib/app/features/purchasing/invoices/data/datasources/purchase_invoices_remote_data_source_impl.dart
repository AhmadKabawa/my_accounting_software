import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';

import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/datasources/purchase_invoice_query_parameters.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/datasources/purchase_invoices_remote_data_source.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/models/purchase_invoice_model.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/models/purchase_invoice_save_exception.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/purchase_invoices_endpoint.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/approved_exchange_rate.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_amounts.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_line_changes.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_list_query.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_supplier_defaults.dart';

import '../models/purchase_invoice_reference_models.dart';
import '../purchase_invoice_reference_endpoints.dart';
import '../../domain/purchase_invoice_reference_data.dart';

class PurchaseInvoicesRemoteDataSourceImpl
    implements PurchaseInvoicesRemoteDataSource {
  const PurchaseInvoicesRemoteDataSourceImpl(this._api);

  final IApiClient _api;

  @override
  Future<ApiResult<PaginatedResult<PurchaseInvoiceModel>>> getInvoices(
    PurchaseInvoiceListQuery query,
  ) async {
    final base = await _getBaseCurrency();
    if (base case ApiFailure<PurchaseCurrencyOption>(:final exception)) {
      return ApiFailure(exception);
    }
    final baseCurrency = (base as ApiSuccess<PurchaseCurrencyOption>).data;
    return _api.getPaginated(
      PurchaseInvoicesEndpoint.invoices,
      fromJson: (row) =>
          PurchaseInvoiceModel.fromJson(
            row,
            baseCurrencyId: baseCurrency.id,
            baseCurrency: baseCurrency,
          ),
      page: query.page,
      limit: query.pageSize,
      parser: PaginatedParserPresets.supabase,
      queryParameters: PurchaseInvoiceQueryParameters.build(query),
    );
  }

  @override
  Future<ApiResult<PurchaseInvoiceModel>> getInvoice(int id) async {
    final base = await _getBaseCurrency();
    if (base case ApiFailure<PurchaseCurrencyOption>(:final exception)) {
      return ApiFailure(exception);
    }
    final baseCurrency = (base as ApiSuccess<PurchaseCurrencyOption>).data;
    return _api.get(
      PurchaseInvoicesEndpoint.invoices,
      queryParameters: {
        'select': PurchaseInvoicesEndpoint.detailSelect,
        'id': 'eq.$id',
        'limit': '1',
      },
      fromJsonList: (rows) => PostgrestValue.single(
        rows,
        (row) => PurchaseInvoiceModel.fromJson(
            row,
            baseCurrencyId: baseCurrency.id,
            baseCurrency: baseCurrency,
          ),
        what: 'purchase invoice',
      ),
    );
  }

  @override
  Future<ApiResult<PurchaseSupplierDefaults>> getSupplierDefaults(int id) =>
      _api.get(
    PurchaseInvoicesEndpoint.suppliers,
    queryParameters: {
      'select': 'id,default_currency_id,payment_terms_days',
      'id': 'eq.$id',
      'is_active': 'eq.true',
      'limit': '1',
    },
    fromJsonList: (rows) => PostgrestValue.single(
      rows,
      (row) {
        final terms = _optionalInt(row['payment_terms_days']);
        if (terms != null && terms < 0) {
          throw const FormatException('Invalid supplier payment terms');
        }
        return PurchaseSupplierDefaults(
          supplierId: _requiredInt(row['id']),
          currencyId: _optionalInt(row['default_currency_id']),
          paymentTermsDays: terms,
        );
      },
      what: 'supplier',
    ),
  );

  @override
  Future<ApiResult<ApprovedExchangeRate>> getLatestApprovedRate({
    required int fromCurrencyId,
    required int toCurrencyId,
    required DateTime onDate,
  }) {
    if (fromCurrencyId == toCurrencyId) {
      return Future.value(
        ApiSuccess(
          ApprovedExchangeRate(
            fromCurrencyId: fromCurrencyId,
            toCurrencyId: toCurrencyId,
            rate: Decimal.one,
            source: 'same_currency',
            rateDate: onDate,
          ),
        ),
      );
    }
    final nextDay = DateTime(onDate.year, onDate.month, onDate.day + 1);
    final exclusiveEnd = PurchaseInvoiceQueryParameters.date(nextDay);
    return _api.get(
      PurchaseInvoicesEndpoint.exchangeRates,
      queryParameters: {
        'select': 'from_currency_id,to_currency_id,rate,source,rate_date',
        'or': '(and(from_currency_id.eq.$fromCurrencyId,'
            'to_currency_id.eq.$toCurrencyId),'
            'and(from_currency_id.eq.$toCurrencyId,'
            'to_currency_id.eq.$fromCurrencyId))',
        'is_approved': 'eq.true',
        'rate_date': 'lt.$exclusiveEnd',
        'order': 'rate_date.desc,id.desc',
        'limit': '1',
      },
      fromJsonList: (rows) => PostgrestValue.single(
        rows,
        (row) {
          final from = _requiredInt(row['from_currency_id']);
          final to = _requiredInt(row['to_currency_id']);
          final rate = Decimal.parse('${row['rate']}');
          if (rate <= Decimal.zero) {
            throw const FormatException('Invalid exchange rate');
          }
          if (!(from == fromCurrencyId && to == toCurrencyId) &&
              !(from == toCurrencyId && to == fromCurrencyId)) {
            throw const FormatException('Unexpected currency pair');
          }
          return ApprovedExchangeRate(
            fromCurrencyId: fromCurrencyId,
            toCurrencyId: toCurrencyId,
            rate: from == fromCurrencyId
                ? rate
                : (Decimal.one / rate).toDecimal(scaleOnInfinitePrecision: 8),
            source: row['source'] as String? ?? 'unknown',
            rateDate: DateTime.parse('${row['rate_date']}'),
          );
        },
        what: 'approved exchange rate',
      ),
    );
  }

  @override
  Future<ApiResult<PurchaseInvoiceModel>> createDraft(
    PurchaseInvoiceDraft draft,
  ) async {
    final validation = _validate(draft);
    if (validation != null) return ApiFailure(validation);
    if (draft.lines.any((line) => line.id != null)) {
      return ApiFailure(ValidationException());
    }

    final header = await _api.post<int>(
      PurchaseInvoicesEndpoint.invoices,
      data: _header(draft),
      options: _representation,
      fromJsonList: _invoiceId,
    );
    if (header case ApiFailure<int>(:final exception)) {
      return ApiFailure(exception);
    }
    final id = (header as ApiSuccess<int>).data;
    final inserted = await _insertItems(id, draft.lines);
    if (inserted case ApiFailure<Unit>(:final exception)) {
      final cleanup = await deleteDraft(id);
      if (cleanup is ApiFailure<Unit>) {
        return _reconcile(id, exception, cleanupFailed: true);
      }
      return ApiFailure(exception);
    }
    return _readAfterWrite(id);
  }

  @override
  Future<ApiResult<PurchaseInvoiceModel>> updateDraft(
    int id,
    PurchaseInvoiceDraft draft,
  ) async {
    final validation = _validate(draft);
    if (validation != null) return ApiFailure(validation);
    final original = await getInvoice(id);
    if (original case ApiFailure<PurchaseInvoiceModel>(:final exception)) {
      return ApiFailure(exception);
    }

    final current = (original as ApiSuccess<PurchaseInvoiceModel>).data.invoice;
    if (!current.isDraft) {
      return ApiFailure(ApiException.erp(errorCode: 'ERP03'));
    }
    final PurchaseInvoiceLineChanges changes;
    try {
      changes = PurchaseInvoiceLineChanges.between(current, draft);
    } on ArgumentError {
      return ApiFailure(ValidationException());
    }

    final updated = await _api.patch<int>(
      PurchaseInvoicesEndpoint.invoices,
      queryParameters: {'id': 'eq.$id', 'doc_status': 'eq.DRAFT'},
      data: _header(draft),
      options: _representation,
      fromJsonList: _invoiceId,
    );
    if (updated case ApiFailure<int>(:final exception)) {
      // A timeout or lost response does not prove nothing was saved.
      return _reconcile(id, exception);
    }

    for (final line in changes.updated) {
      final result = await _api.patch<int>(
        PurchaseInvoicesEndpoint.items,
        queryParameters: {
          'id': 'eq.${line.id}',
          'purchase_invoice_id': 'eq.$id',
        },
        data: _item(id, line),
        options: _representation,
        fromJsonList: _invoiceId,
      );
      if (result case ApiFailure<int>(:final exception)) {
        return _reconcile(id, exception);
      }
    }

    if (changes.added.isNotEmpty) {
      final inserted = await _insertItems(id, changes.added);
      if (inserted case ApiFailure<Unit>(:final exception)) {
        return _reconcile(id, exception);
      }
    }

    // Remove only deleted rows, after new/updated lines have been persisted.
    if (changes.removedIds.isNotEmpty) {
      final removed = await _api.delete(
        PurchaseInvoicesEndpoint.items,
        queryParameters: {
          'purchase_invoice_id': 'eq.$id',
          'id': 'in.(${changes.removedIds.join(',')})',
        },
      );
      if (removed case ApiFailure<Unit>(:final exception)) {
        return _reconcile(id, exception);
      }
    }
    return _readAfterWrite(id);
  }

  Future<ApiResult<PurchaseInvoiceModel>> _readAfterWrite(int id) async {
    final latest = await getInvoice(id);
    if (latest case ApiFailure<PurchaseInvoiceModel>(:final exception)) {
      return ApiFailure(
        PurchaseInvoiceSaveException(
          invoiceId: id,
          cause: exception,
          current: null,
          cleanupFailed: false,
        ),
      );
    }
    return latest;
  }

  Future<ApiResult<PurchaseInvoiceModel>> _reconcile(
    int id,
    AppException cause, {
    bool cleanupFailed = false,
  }) async {
    final latest = await getInvoice(id);
    return ApiFailure(
      PurchaseInvoiceSaveException(
        invoiceId: id,
        cause: cause,
        current: latest is ApiSuccess<PurchaseInvoiceModel>
            ? latest.data
            : null,
        cleanupFailed: cleanupFailed,
      ),
    );
  }

  @override
  Future<ApiResult<Unit>> deleteDraft(int id) => _api.delete(
    PurchaseInvoicesEndpoint.invoices,
    queryParameters: {'id': 'eq.$id', 'doc_status': 'eq.DRAFT'},
  );

  @override
  Future<ApiResult<Map<String, Object?>>> postInvoice(int id) => _api.post(
    PurchaseInvoicesEndpoint.postInvoice,
    data: {'p_invoice_id': id},
    fromJson: (row) => row,
  );

  Future<ApiResult<PurchaseCurrencyOption>> _getBaseCurrency() => _api.get(
    PurchaseInvoicesEndpoint.currencies,
    queryParameters: {
      'select': PurchaseInvoiceReferenceEndpoints.currencySelect,
      'is_base': 'eq.true',
      'limit': '1',
    },
    fromJsonList: (rows) => PostgrestValue.single(
      rows,
      PurchaseInvoiceReferenceModels.currency,
      what: 'base currency',
    ),
  );

  Future<ApiResult<Unit>> _insertItems(
    int id,
    List<PurchaseInvoiceLineDraft> lines,
  ) => _api.post<Unit>(
    PurchaseInvoicesEndpoint.items,
    data: [for (final line in lines) _item(id, line)],
    options: Options(headers: {'Prefer': 'return=minimal'}),
    fromJson: (_) => unit,
  );

  Map<String, Object?> _header(PurchaseInvoiceDraft draft) {
    final totals = draft.calculateTotals();
    return {
      'supplier_id': draft.supplierId,
      'branch_id': draft.branchId,
      'currency_id': draft.currencyId,
      'exchange_rate': draft.exchangeRate.toString(),
      'invoice_number': PostgrestValue.nullableTrim(draft.invoiceNumber),
      'invoice_date': PurchaseInvoiceQueryParameters.date(draft.invoiceDate),
      'due_date': draft.dueDate == null
          ? null
          : PurchaseInvoiceQueryParameters.date(draft.dueDate!),
      'subtotal': totals.subtotal.toPlainString(),
      'discount': totals.invoiceDiscount.toPlainString(),
      'tax': totals.tax.toPlainString(),
      'total_amount': totals.total.toPlainString(),
      'notes': PostgrestValue.nullableTrim(draft.notes),
      // Both INSERT and PATCH omit status: INSERT defaults to DRAFT.
    };
  }

  Map<String, Object?> _item(int id, PurchaseInvoiceLineDraft line) {
    final amounts = PurchaseInvoiceAmounts.calculateLine(
      PurchaseInvoiceLineInput(
        quantity: line.quantity,
        unitCost: line.unitCost,
        discount: line.discount,
        tax: line.tax,
      ),
    );
    return {
      'purchase_invoice_id': id,
      'variant_id': line.variantId,
      'warehouse_id': line.warehouseId,
      'quantity': line.quantity.toString(),
      'unit_cost': line.unitCost.toPlainString(),
      'discount': line.discount.toPlainString(),
      'tax_rate_id': line.taxRateId,
      'tax_amount': line.tax.toPlainString(),
      'total_cost': amounts.total.toPlainString(),
      'notes': PostgrestValue.nullableTrim(line.notes),
    };
  }

  static AppException? _validate(PurchaseInvoiceDraft draft) {
    try {
      draft.validate();
      return null;
    } on ArgumentError {
      return ValidationException();
    } on CurrencyMismatchException {
      return ApiException.erp(errorCode: 'ERP10');
    }
  }

  static Options get _representation =>
      Options(headers: {'Prefer': 'return=representation'});

  static int _invoiceId(List<Object?> rows) => PostgrestValue.single(
    rows,
    (row) => _requiredInt(row['id']),
    what: 'purchase invoice or item',
  );

  static int _requiredInt(Object? value) {
    final id = _optionalInt(value);
    if (id == null || id <= 0) throw const FormatException('Missing identifier');
    return id;
  }

  static int? _optionalInt(Object? value) {
    if (value == null) return null;
    final id = value is int ? value : int.tryParse('$value');
    if (id == null) throw const FormatException('Invalid integer');
    return id;
  }
}
