import 'package:accounting_software/app/core/storage/pending_write.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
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
    this.writes,
  });

  final PendingWrites? writes;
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
    Future<ApiResult<PurchaseInvoiceModel?>> read(String select) =>
        _api.get<PurchaseInvoiceModel?>(
          PurchaseInvoicesEndpoint.invoices,
          queryParameters: {'select': select, 'id': 'eq.$id', 'limit': '1'},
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

    var result = await read(PurchaseInvoicesEndpoint.detailSelectWithFx);
    if (result case ApiFailure<PurchaseInvoiceModel?>(
      exception: ApiException(errorCode: '42703', :final message),
    ) when message.contains('fx_selection')) {
      result = await read(PurchaseInvoicesEndpoint.detailSelect);
    }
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
    required int branchId,
    required DateTime onDate,
  }) => _api.post(
    PurchaseInvoicesEndpoint.purchaseFxRate,
    data: {
      'p_currency_id': fromCurrencyId,
      'p_invoice_date': PurchaseInvoiceQueryParameters.date(onDate),
      'p_branch_id': branchId,
    },
    fromJson: (row) {
      final rate = Decimal.parse('${row['exchange_rate']}');
      if (rate <= Decimal.zero) {
        throw const FormatException('Invalid approved exchange rate');
      }
      final rateDate = row['rate_date'] == null
          ? null
          : DateTime.parse('${row['rate_date']}');
      final maxAgeHours = row['max_age_hours'] == null
          ? null
          : Decimal.parse('${row['max_age_hours']}');
      final maxDeviation = row['max_deviation_percent'] == null
          ? null
          : Decimal.parse('${row['max_deviation_percent']}');
      final options = FxRateOptions.tryFromJson(row);
      final direct = Decimal.tryParse(row['quote'].toString());
      final side = row['side'];
      return ApprovedExchangeRate(
        fromCurrencyId: fromCurrencyId,
        toCurrencyId: toCurrencyId,
        rate: rate,
        source: row['source'] as String? ?? 'unknown',
        rateId: int.tryParse(row['rate_id']?.toString() ?? ''),
        rateDate: rateDate,
        isStale: row['is_stale'] as bool? ?? false,
        maxAgeHours: maxAgeHours,
        maxDeviationPercent: maxDeviation,
        options: options,
        legacyRate: options == null && direct != null && side is String
            ? FxRateSelection(FxRateSide.fromCode(side), formatFxRate(direct))
            : null,
      );
    },
  );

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

    if (invoiceId == null) return _createOnce(draft);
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
      return ApiFailure(exception);
    }

    final savedId = (saved as ApiSuccess<int>).data;
    return _readAfterWrite(savedId);
  }

  bool _isTimeout(AppException exception) =>
      exception is ApiException && exception.type == ApiExceptionType.timeout;

  Future<ApiResult<PurchaseInvoiceModel>> _createOnce(PurchaseInvoiceDraft draft) async {
    final body = <String, dynamic>{
      'p_header': _header(draft),
      'p_items': [for (final line in draft.lines) _item(line)],
    };
    final ledger = writes;
    if (ledger == null) return ApiFailure(CacheException());
    try {
      final result = await ledger.run('invoice.${draft.branchId}.${draft.supplierId}', body, (op) async {
        final data = {...op.body, 'p_request_id': op.id};
        Future<Map<String, dynamic>?> lookup() async {
          op.ensureCurrent();
          final result = await _api.post<Map<String, dynamic>?>(
            const AppEndpoint('/rest/v1/rpc/get_purchase_invoice_draft_receipt'),
            data: data,
          );
          op.ensureCurrent();
          return result.when(success: (row) => row, failure: (e) => throw e);
        }
        var row = op.resuming ? await lookup() : null;
        if (row == null) {
          if (!op.matches(body)) throw ValidationException();
          final created = await _api.post<Map<String, dynamic>>(
            const AppEndpoint('/rest/v1/rpc/create_purchase_invoice_draft_once'),
            data: data, fromJson: (row) => row,
          );
          if (created case ApiFailure<Map<String, dynamic>>(:final exception)) {
            if (!_isTimeout(exception)) throw exception;
            row = await lookup();
            if (row == null) throw exception;
          } else {
            row = (created as ApiSuccess<Map<String, dynamic>>).data;
          }
        }
        op.ensureCurrent();
        final id = _requiredInt(row['invoice_id']);
        if (!op.matches(body)) {
          return ApiFailure<PurchaseInvoiceModel>(PurchaseInvoiceSaveException(
            invoiceId: id, cause: ValidationException(), current: null, cleanupFailed: false,
          ));
        }
        return _readAfterWrite(id);
      });
      return result;
    } on AppException catch (error) {
      return ApiFailure(error);
    }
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
    'exchange_rate_reason': PostgrestValue.nullableTrim(
      draft.exchangeRateReason,
    ),
    if (draft.fxSelection case final selected?)
      'fx_selection': {
        'side': selected.side.code,
        'quote': selected.amount.toString(),
        'rate_id': draft.fxRateId,
      },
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
