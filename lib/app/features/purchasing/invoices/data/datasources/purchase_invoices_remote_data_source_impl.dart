import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';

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
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_list_query.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_supplier_defaults.dart';

import '../models/purchase_invoice_reference_models.dart';
import '../purchase_invoice_reference_endpoints.dart';
import '../../domain/purchase_invoice_reference_data.dart';

class PurchaseInvoicesRemoteDataSourceImpl
    implements PurchaseInvoicesRemoteDataSource {
  const PurchaseInvoicesRemoteDataSourceImpl(
    this._api, {
    required this.canReadCosts,
  });

  final IApiClient _api;
  final bool Function() canReadCosts;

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
      fromJson: (row) => PurchaseInvoiceModel.fromJson(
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
    final costs = canReadCosts()
        ? await _getItemCosts(id)
        : const ApiSuccess<Map<int, Map<String, Object?>>>({});
    if (costs case ApiFailure<Map<int, Map<String, Object?>>>(
      :final exception,
    )) {
      return ApiFailure(exception);
    }
    final itemCosts =
        (costs as ApiSuccess<Map<int, Map<String, Object?>>>).data;
    final result = await _api.get<PurchaseInvoiceModel?>(
      PurchaseInvoicesEndpoint.invoices,
      queryParameters: {
        'select': PurchaseInvoicesEndpoint.detailSelect,
        'id': 'eq.$id',
        'limit': '1',
      },
      fromJsonList: (rows) => rows.isEmpty
          ? null
          : PostgrestValue.single(
              rows,
              (row) => PurchaseInvoiceModel.fromJson(
                _withItemCosts(row, canReadCosts() ? itemCosts : const {}),
                baseCurrencyId: baseCurrency.id,
                baseCurrency: baseCurrency,
              ),
              what: 'purchase invoice',
            ),
    );
    return result.when(
      success: (model) => model == null
          ? ApiFailure(ApiException.notFound())
          : ApiSuccess(model),
      failure: ApiFailure.new,
    );
  }

  /// Empty when the caller may not see costs; the invoice itself still loads.
  Future<ApiResult<Map<int, Map<String, Object?>>>> _getItemCosts(int id) =>
      _api.get<Map<int, Map<String, Object?>>>(
        PurchaseInvoicesEndpoint.itemCosts,
        queryParameters: {
          'select': 'id,unit_cost,total_cost',
          'purchase_invoice_id': 'eq.$id',
        },
        fromJsonList: (rows) => {
          for (final row in rows.cast<Map<String, dynamic>>())
            _requiredInt(row['id']): row,
        },
      );

  static Map<String, Object?> _withItemCosts(
    Map<String, Object?> invoice,
    Map<int, Map<String, Object?>> costs,
  ) {
    final items = invoice['purchase_invoice_items'] as List<Object?>?;
    if (items == null) return invoice;
    return {
      ...invoice,
      'purchase_invoice_items': <Object?>[
        for (final item in items.cast<Map<String, Object?>>())
          <String, Object?>{
            ...item,
            'unit_cost': costs[_requiredInt(item['id'])]?['unit_cost'],
            'total_cost': costs[_requiredInt(item['id'])]?['total_cost'],
          },
      ],
    };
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
        fromJsonList: (rows) => PostgrestValue.single(rows, (row) {
          final terms = _optionalInt(row['payment_terms_days']);
          if (terms != null && terms < 0) {
            throw const FormatException('Invalid supplier payment terms');
          }
          return PurchaseSupplierDefaults(
            supplierId: _requiredInt(row['id']),
            currencyId: _optionalInt(row['default_currency_id']),
            paymentTermsDays: terms,
          );
        }, what: 'supplier'),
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
        'or':
            '(and(from_currency_id.eq.$fromCurrencyId,'
            'to_currency_id.eq.$toCurrencyId),'
            'and(from_currency_id.eq.$toCurrencyId,'
            'to_currency_id.eq.$fromCurrencyId))',
        'is_approved': 'eq.true',
        'rate_date': 'lt.$exclusiveEnd',
        'order': 'rate_date.desc,id.desc',
        'limit': '1',
      },
      fromJsonList: (rows) => PostgrestValue.single(rows, (row) {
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
      }, what: 'approved exchange rate'),
    );
  }

  @override
  Future<ApiResult<PurchaseInvoiceModel>> createDraft(
    PurchaseInvoiceDraft draft,
  ) => _save(null, draft);

  @override
  Future<ApiResult<PurchaseInvoiceModel>> updateDraft(
    int id,
    PurchaseInvoiceDraft draft,
  ) => _save(id, draft);

  /// The RPC validates the complete payload and writes the header and every
  /// line in one database transaction. The server owns all persisted totals.
  Future<ApiResult<PurchaseInvoiceModel>> _save(
    int? invoiceId,
    PurchaseInvoiceDraft draft,
  ) async {
    final validation = _validate(draft);
    if (validation != null) return ApiFailure(validation);
    if (invoiceId != null && invoiceId <= 0) {
      return ApiFailure(ValidationException());
    }
    if (invoiceId == null && draft.lines.any((line) => line.id != null)) {
      return ApiFailure(ValidationException());
    }

    final saved = await _api.post<int>(
      PurchaseInvoicesEndpoint.saveDraft,
      data: {
        'p_invoice_id': invoiceId,
        'p_header': _header(draft),
        'p_items': [for (final line in draft.lines) _item(line)],
      },
      fromJson: (row) => _requiredInt(row['invoice_id']),
    );

    if (saved case ApiFailure<int>(:final exception)) {
      if (_isTimeout(exception)) {
        if (invoiceId == null) {
          final recoveredId = await _findCreatedInvoiceId(draft);
          if (recoveredId != null) return _readAfterWrite(recoveredId);
        } else {
          // The transaction is atomic, but the response may have been lost.
          // Do not issue a blind retry or a second write; require a reload.
          return ApiFailure(
            PurchaseInvoiceSaveException(
              invoiceId: invoiceId,
              cause: exception,
              current: null,
              cleanupFailed: false,
            ),
          );
        }
      }
      return ApiFailure(exception);
    }

    final savedId = (saved as ApiSuccess<int>).data;
    return _readAfterWrite(savedId);
  }

  bool _isTimeout(AppException exception) =>
      exception is ApiException && exception.type == ApiExceptionType.timeout;

  /// A create response can be lost after commit. The supplier invoice number
  /// is unique per supplier, so it is the only safe lookup key available.
  Future<int?> _findCreatedInvoiceId(PurchaseInvoiceDraft draft) async {
    final invoiceNumber = PostgrestValue.nullableTrim(draft.invoiceNumber);
    if (invoiceNumber == null) return null;

    final result = await _api.get<int>(
      PurchaseInvoicesEndpoint.invoices,
      queryParameters: {
        'select': 'id',
        'supplier_id': 'eq.${draft.supplierId}',
        'invoice_number': 'eq.$invoiceNumber',
        'limit': '1',
      },
      fromJsonList: (rows) => PostgrestValue.single(
        rows,
        (row) => _requiredInt(row['id']),
        what: 'created purchase invoice',
      ),
    );
    return result is ApiSuccess<int> ? result.data : null;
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

  Map<String, Object?> _header(PurchaseInvoiceDraft draft) => {
    'supplier_id': draft.supplierId,
    'branch_id': draft.branchId,
    'currency_id': draft.currencyId,
    'exchange_rate': draft.exchangeRate.toString(),
    'invoice_number': PostgrestValue.nullableTrim(draft.invoiceNumber),
    'invoice_date': PurchaseInvoiceQueryParameters.date(draft.invoiceDate),
    'due_date': draft.dueDate == null
        ? null
        : PurchaseInvoiceQueryParameters.date(draft.dueDate!),
    'discount': draft.invoiceDiscount.toPlainString(),
    'notes': PostgrestValue.nullableTrim(draft.notes),
  };

  Map<String, Object?> _item(PurchaseInvoiceLineDraft line) => {
    if (line.id != null) 'id': line.id,
    'variant_id': line.variantId,
    'warehouse_id': line.warehouseId,
    'quantity': line.quantity.toString(),
    'unit_cost': line.unitCost.toPlainString(),
    'discount': line.discount.toPlainString(),
    'tax_rate_id': line.taxRateId,
    'tax_amount': line.tax.toPlainString(),
    'notes': PostgrestValue.nullableTrim(line.notes),
  };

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

  static int _requiredInt(Object? value) {
    final id = _optionalInt(value);
    if (id == null || id <= 0)
      throw const FormatException('Missing identifier');
    return id;
  }

  static int? _optionalInt(Object? value) {
    if (value == null) return null;
    final id = value is int ? value : int.tryParse('$value');
    if (id == null) throw const FormatException('Invalid integer');
    return id;
  }
}
