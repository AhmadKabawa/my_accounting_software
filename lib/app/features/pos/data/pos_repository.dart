import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import '../domain/pos_models.dart';
import '../domain/pos_collection_models.dart';
import '../domain/pos_final_models.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_list_query.dart';
import '../domain/pos_read_records.dart';
import '../domain/pos_shift_history.dart';
import '../domain/pos_shift_read_repository.dart';
import 'pos_endpoints.dart';

class PosRepository implements PosCollectionGateway, PosShiftReadRepository {
  const PosRepository(this._api);
  final IApiClient _api;
  T _unwrap<T>(
    ApiResult<T> result, {
    bool posRpc = false,
    bool closingShift = false,
  }) => result.when(
    success: (value) => value,
    failure: (error) {
      if (closingShift &&
          error is ApiException &&
          error.errorCode == 'ERP22' &&
          error.details == 'POS_RECOUNT_REQUIRED') {
        throw ValidationFailure(
          messageKey: PosKeys.cashRecountRequired,
          statusCode: error.statusCode,
        );
      }
      if (posRpc && error is ApiException && error.errorCode == 'PGRST202') {
        // The frontend owns this translation key. The backend branch remains
        // independently buildable before the frontend branch is integrated.
        for (final key in PosKeys.values) {
          if (key.name == 'serviceNotActivated') {
            throw ServerFailure(messageKey: key, statusCode: error.statusCode);
          }
        }
        throw ServerFailure(statusCode: error.statusCode);
      }
      throw ExceptionMapper.map(error);
    },
  );
  Future<PosJson> rpc(String name, PosJson args) async => _unwrap(
    await _api.post<PosJson>(
      PosEndpoints.rpc(name),
      data: args,
      fromJson: (j) => j,
    ),
    posRpc: name.startsWith('pos_'),
    closingShift: name == 'pos_close_shift',
  );
  @override
  Future<CollectionCustomerPage> collectionCustomers(int session, String query, int offset) async =>
      CollectionCustomerPage.fromJson(await rpc('pos_collection_customers', {
        'p_session': session, 'p_search': query, 'p_offset': offset,
      }));
  @override
  Future<CollectionContext> collectionContext(int session, int customer) async =>
      CollectionContext.fromJson(await rpc('pos_collection_context', {
        'p_session': session, 'p_customer': customer,
      }));
  @override
  Future<CollectionReply> collectionPost(CollectionRequest request) async =>
      CollectionReply.fromJson(await rpc('pos_post_collection', {'p_request': request.toJson()}));
  @override
  Future<CollectionReply> collectionStatus(String id) async =>
      CollectionReply.fromJson(await rpc('pos_collection_status', {'p_request_id': id}));
  @override
  Future<CollectionReply> collectionCancel(CollectionRequest request) async =>
      CollectionReply.fromJson(await rpc('pos_cancel_collection', {'p_request': request.toJson()}));

  Future<List<PosJson>> rows(String name, PosJson args) async => _unwrap(
    await _api.post<List<PosJson>>(
      PosEndpoints.rpc(name), data: args, fromJsonList: posRows,
    ),
    posRpc: name.startsWith('pos_'),
  );
  Future<List<PosJson>> _get(AppEndpoint endpoint, PosJson query) async =>
      _unwrap(await _api.get<List<PosJson>>(endpoint,queryParameters:query,fromJsonList:posRows));
  Future<List<PosShiftSession>> sessions(String user, {bool manager=false}) async =>
      (await _get(PosEndpoints.sessions,{'select':'id,uuid,pos_terminal_id,cashier_user_id,opened_at,status,pos_terminals!inner(name,branch_id)',
        'status':'eq.OPEN',if(!manager)'cashier_user_id':'eq.$user','order':'opened_at.desc'}))
          .map(PosShiftSession.new).toList();
  Future<List<PosCashCurrency>> openingCurrencies(int terminal) async =>
      (await rows('pos_opening_currencies',{'p_terminal':terminal}))
        .map(PosCashCurrency.fromJson).toList();
  Future<PosShiftOpenResult> openShift(int terminal, List<PosJson> opening, String uuid) async =>
      PosShiftOpenResult.fromJson(await rpc('pos_open_shift',
        {'p_terminal':terminal,'p_uuid':uuid,'p_opening':opening}));
  Future<Decimal?> saleDiscountCapPercent(int session) async {
    final policy = await rpc('pos_sale_policy', {'p_session': session});
    final cap = policy['discount_cap_percent'];
    return cap == null ? null : posDecimal(cap);
  }

  Future<PosShiftSummary> shiftSummary(int session) async =>
      PosShiftSummary.fromJson(await rpc('pos_shift_summary',{'p_session':session}));
  Future<List<PosCashCurrency>> cashCurrencies(int session) async =>
      (await rows('pos_cash_currencies',{'p_session':session}))
        .map(PosCashCurrency.fromJson).toList();
  Future<List<PosCashCountResult>> expectedCash(int session,List<PosJson> counts,
      String attempt,{String? recountReason}) async =>
      (await rows('pos_expected_cash',{'p_session':session,'p_counts':counts,
        'p_attempt':attempt,'p_recount_reason':recountReason}))
          .map(PosCashCountResult.fromJson).toList();
  Future<PosShiftCloseResult> closeShift(int session,List<PosJson> counts,String attempt) async =>
      PosShiftCloseResult.fromJson(await rpc('pos_close_shift',
        {'p_session':session,'p_counts':counts,'p_attempt':attempt}));
  Future<List<PosReconciliation>> reconciliations(int branch) async =>
      (await rows('pos_reconciliations',{'p_branch':branch}))
        .map(PosReconciliation.fromJson).toList();
  Future<List<PosHeldDraft>> heldDrafts(int session) async =>
      (await rows('pos_held_drafts',{'p_session':session}))
        .map(PosHeldDraft.fromJson).toList();
  Future<List<PosDraftPriceWarning>> heldDraftPriceWarnings(
    int session,
    String uuid,
  ) async {
    final draft = await rpc('pos_read_draft', {
      'p_session': session,
      'p_uuid': uuid,
    });
    final saleId = _decodeRead(() => draft['id'] as int);
    final warnings = await rows('get_draft_price_warnings', {
      'p_sale_id': saleId,
    });
    if (warnings.isEmpty) return const [];
    return _decodeRead(() {
      final namesByVariant = <Object?, String?>{};
      for (final item in posRows(draft['items'])) {
        namesByVariant.putIfAbsent(
          item['variant_id'],
          () => PosVariant(item).title,
        );
      }
      return List<PosDraftPriceWarning>.unmodifiable(
        warnings.map((warning) {
          final currency = warning['price_currency_id'] as int;
          final current = warning['current_price'];
          return (
            productName: namesByVariant[warning['variant_id']],
            lockedPrice: Money.fromRaw(warning['locked_price'], currency),
            currentPrice: current == null ? null : Money.fromRaw(current, currency),
          );
        }),
      );
    });
  }

  Future<List<PosPaymentAccount>> paymentAccounts(int session) async =>
      (await rows('pos_payment_accounts',{'p_session':session}))
        .map(PosPaymentAccount.fromJson).toList();
  Future<PosPaymentPreview> paymentPreview(int session,int currency,String uuid,
      List<PosJson> tenders,PosJson? change) async =>
      PosPaymentPreview.fromJson(await rpc('pos_payment_preview',{
        'p_session':session,'p_currency':currency,'p_uuid':uuid,
        'p_tenders':tenders,'p_change':change}));
  Future<PosRemainingTender> remainingTender(int session,String uuid,List<PosJson> tenders,
      int account,String method) async =>
      PosRemainingTender.fromJson(await rpc('pos_remaining_tender',{
        'p_session':session,'p_uuid':uuid,'p_tenders':tenders,
        'p_account':account,'p_method':method}));
  Future<List<PosJson>> currencies() => _get(PosEndpoints.currencies,
    {'select':'id,code,name,symbol,decimal_places,rounding_method,is_base,is_active','order':'is_base.desc,code'});
  Future<List<PosJson>> customers(int session,String query,{int offset=0}) =>
      rows('pos_customer_search',{'p_session':session,'p_query':query,'p_offset':offset});
  Future<PosJson> customerContext(int session,int customer,int currency) =>
      rpc('pos_customer_context',{'p_session':session,'p_customer':customer,'p_currency':currency});
  Future<PosJson> catalogFacets(int session, int list) => rpc(
    'pos_catalog_facets',
    {'p_session': session, 'p_list': list},
  );
  Future<List<PosJson>> categories() => _get(PosEndpoints.categories,{'select':'id,name','order':'name'});
  Future<List<PosJson>> lists(int branch,int terminal,{int? customer}) =>
      rows('get_allowed_price_lists',{'p_branch':branch,'p_terminal':terminal,'p_customer':customer});
  Future<List<PosVariant>> catalog(int session,int list,String query,
      {bool barcode=false,bool available=true,int? category,String? color,String? size,int offset=0,int? product,int? invoiceCurrency}) async =>
      (await rows('pos_catalog_lookup',{'p_session':session,'p_list':list,'p_query':query,
        'p_barcode':barcode,'p_available':available,'p_category':category,'p_color':color,
        'p_size':size,'p_offset':offset,'p_product':product,'p_invoice_currency':invoiceCurrency})).map(PosVariant.new).toList();
  Future<List<PosCatalogProduct>> catalogProducts(
    int terminal,
    int priceList,
    int currency, {
    String query = '',
    int? category,
    bool onlyAvailable = true,
    PosCatalogSort sort = PosCatalogSort.name,
    int limit = 60,
    int offset = 0,
  }) async {
    final result = await rows('pos_catalog_products', {
      'p_terminal': terminal,
      'p_price_list': priceList,
      'p_currency': currency,
      'p_query': query,
      'p_category': category,
      'p_only_available': onlyAvailable,
      'p_sort': sort.wireValue,
      'p_limit': limit,
      'p_offset': offset,
    });
    return _decodeRead(() => result.map(PosCatalogProduct.new).toList());
  }

  Future<List<PosCatalogProduct>> catalogPage(
    int terminal,
    int priceList,
    int currency, {
    required List<int>? favorites,
    String query = '',
    int? category,
    bool onlyAvailable = true,
    PosCatalogSort sort = PosCatalogSort.name,
    int limit = 60,
    int offset = 0,
  }) async {
    if (favorites == null) {
      return catalogProducts(terminal, priceList, currency, query: query,
        category: category, onlyAvailable: onlyAvailable, sort: sort, limit: limit, offset: offset);
    }
    if (favorites.isEmpty) return const [];
    final result = await rows('pos_catalog_favorite_products', {
      'p_favorite_product_ids': favorites,
      'p_terminal': terminal,
      'p_price_list': priceList,
      'p_currency': currency,
      'p_query': query,
      'p_category': category,
      'p_only_available': onlyAvailable,
      'p_sort': sort.wireValue,
      'p_limit': limit,
      'p_offset': offset,
    });
    return _decodeRead(() => result.map(PosCatalogProduct.new).toList());
  }

  Future<List<PosProductVariant>> productVariants(
    int terminal,
    int priceList,
    int currency,
    int product,
  ) async {
    final result = await rows('pos_product_variants', {
      'p_terminal': terminal,
      'p_price_list': priceList,
      'p_currency': currency,
      'p_product': product,
    });
    return _decodeRead(() => result.map(PosProductVariant.new).toList());
  }

  Future<List<PosCatalogCategory>> catalogCategories(int terminal) async {
    final result = await rows('pos_catalog_categories', {'p_terminal': terminal});
    return _decodeRead(() => result.map(PosCatalogCategory.new).toList());
  }

  Future<Map<int, String>> catalogSwatchColors(int product) async {
    final data = await rpc('get_product_context', {'p_product': product});
    return _decodeRead(() {
      final byColor = {
        for (final color in posRows(data['colors']))
          color['id']: color['swatch_hex'] as String?,
      };
      return {
        for (final variant in posRows(data['variants']))
          if (byColor[variant['color_id']] case final String hex)
            (variant['id'] as int): hex,
      };
    });
  }

  Future<PosShiftBalances> shiftBalances(int session) async {
    final json = await rpc('pos_shift_balances', {'p_session': session});
    if (json['session_id'] != session) {
      throw StateError('Invalid shift balances projection');
    }
    return _decodeRead(() => PosShiftBalances(json));
  }

  Future<PosCustomerContext> typedCustomerContext(
    int session,
    int customer,
    int currency,
  ) async => PosCustomerContext(await customerContext(session, customer, currency));

  // Decode the entire typed projection at the data boundary; a malformed
  // backend response is a read failure, never an exception from a widget.
  T _decodeRead<T>(T Function() decode) {
    try {
      return decode();
    } on FormatException {
      throw const ServerFailure();
    } on TypeError {
      throw const ServerFailure();
    }
  }

  @override
  Future<PosReadPage<PosShiftExpenseRecord>> shiftExpenses(
    int session, PosListQuery query,
  ) async {
    final json = await rpc('pos_my_shift_expenses', {
      'p_session': session,
      'p_search': query.search,
      'p_sort': query.order,
      'p_limit': query.pageSize,
      'p_offset': query.offset,
    });
    return _decodeRead(() {
      final page = posReadPage(json, query, PosShiftExpenseRecord.fromJson);
      return (page: page, counts: [page.totalCount, json['unreviewed_count'] as int]);
    });
  }

  @override
  Future<PosReadPage<PosShiftHistoryRecord>> shiftHistory(PosListQuery query) async {
    final json = await rpc('pos_shift_history', {
      'p_query': {
        'search': query.search,
        'sort': query.order,
        'limit': query.pageSize,
        'offset': query.offset,
        if (query.from case final date?) 'from': DateOnly.toApiString(date),
        if (query.through case final date?) 'through': DateOnly.toApiString(date),
        if (query.cashier case final id?) 'cashier_id': id,
        if (query.terminal case final id?) 'terminal_id': id,
        if (query.status case final status?) 'status': status,
      },
    });
    return _decodeRead(() {
      final page = posReadPage(json, query, PosShiftHistoryRecord.fromJson);
      return (page: page, counts: [page.totalCount, json['open_count'] as int]);
    });
  }

  @override
  Future<PosShiftOptionsPage> shiftHistoryOptions(
    PosShiftOptionKind kind, String search, int offset,
  ) async {
    final json = await rpc('pos_shift_history_options', {
      'p_kind': kind.name, 'p_search': search, 'p_offset': offset,
    });
    return _decodeRead(() => (
      rows: posRows(json['rows']).map((row) => PosShiftOption(
        id: row['id'] as String,
        label: row['label'] as String,
      )).toList(growable: false),
      totalCount: json['total_count'] as int,
    ));
  }

  @override
  Future<PosShiftHistoryDetail> shiftHistoryDetail(int id) async {
    if (id <= 0) throw const NotFoundFailure();
    final metadata = await rpc('pos_shift_history_entry', {'p_session': id});
    if (metadata.isEmpty) throw const NotFoundFailure();
    final session = _decodeRead(() => PosShiftHistoryRecord.fromJson(metadata));
    if (session.id != id) throw const ServerFailure();
    if (!session.isOpen) {
      final payload = await rpc('pos_closed_shift_detail', {'p_session': id});
      final detail = _decodeRead(() => PosClosedShiftDetail.fromJson(payload));
      if (detail.session.id != id || detail.session.isOpen) throw const ServerFailure();
      return (session: detail.session, closed: detail, live: null);
    }
    PosHistoryBalances? live;
    if (session.canViewBalances) {
      final payload = await rpc('pos_shift_balances', {'p_session': id});
      if (payload['session_id'] != id) throw const ServerFailure();
      live = _decodeRead(() => PosHistoryBalances(
        sessionId: payload['session_id'] as int,
        asOf: DateTime.parse(payload['as_of'] as String),
        lines: List.unmodifiable(posRows(payload['lines']).map((row) {
          final currency = row['currency_id'] as int;
          Money amount(String field) => Money.parse(row[field] as String, currency);
          return PosHistoryBalanceLine(
            accountId: row['account_id'] as int,
            currencyCode: row['currency_code'] as String,
            paymentMethod: row['payment_method'] as String?,
            opening: amount('opening'),
            receipts: amount('receipts'),
            payouts: amount('payouts'),
            changeGiven: amount('change_given'),
            expected: amount('expected'),
          );
        })),
      ));
    }
    return (session: session, closed: null, live: live);
  }

  Future<PosJson> save(int session,PosBasket basket) => rpc('pos_save_draft',{
    'p_session':session,'p_uuid':basket.uuid,'p_header':basket.header,'p_items':basket.items});
  Future<PosJson> status(String uuid) => rpc('pos_checkout_status',{'p_uuid':uuid});
  Future<PosJson> checkout(PosJson request) => rpc('pos_checkout',request);
  Future<void> discard(int session,String uuid) async {
    _unwrap(await _api.post<Unit>(PosEndpoints.rpc('pos_discard_draft'),
      data:{'p_session': session,'p_uuid':uuid}), posRpc: true);
  }
}
