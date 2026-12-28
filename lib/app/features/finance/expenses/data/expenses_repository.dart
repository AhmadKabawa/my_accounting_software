import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:dartz/dartz.dart';
import 'pos_expense_remote.dart';
import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense.dart';

class ExpensesRepository {
  const ExpensesRepository(this.api, {this.preferences});
  final StorageService? preferences;

  StorageKey _cashAccountKey(String user, int branch) =>
      StorageKey('finance.expense.cash_account.$user.$branch');

  Future<int?> lastCashAccount(String user, int branch) async {
    try {
      return await preferences?.read<int>(_cashAccountKey(user, branch));
    } catch (_) {
      return null;
    }
  }

  Future<void> rememberCashAccount(String user, int branch, int account) async {
    try {
      await preferences?.write<int>(_cashAccountKey(user, branch), account);
    } catch (_) {
      // A local preference failure cannot reverse a durable expense save.
    }
  }

  final IApiClient api;
  static const endpoint = AppEndpoint('/rest/v1/expenses');
  static const fields =
      'id,branch_id,expense_category_id,financial_account_id,'
      'payee_party_id,reference_number,amount,currency_id,expense_date,status,'
      'notes,receipt_image_path,reviewed_at,review_note,reversal_of_id,fx_quote,'
      'category:expense_categories(name),account:financial_accounts(name),'
      'payee:parties(name),currency:currencies(id,code,decimal_places)';

  static Expense decode(Map<String, dynamic> json) {
    final currency = json['currency'] as Map<String, dynamic>;
    final currencyId = json['currency_id'] as int;
    return Expense(
      id: json['id'] as int,
      branchId: json['branch_id'] as int,
      categoryId: json['expense_category_id'] as int,
      accountId: json['financial_account_id'] as int,
      payeeId: json['payee_party_id'] as int?,
      money: Money.fromRaw(json['amount'], currencyId),
      currency: ExpenseCurrency(
        currencyId,
        currency['code'] as String,
        currency['decimal_places'] as int,
      ),
      date: DateTime.parse(json['expense_date'] as String).toLocal(),
      status: json['status'] as String,
      category: (json['category'] as Map?)?['name'] as String? ?? '',
      account: (json['account'] as Map?)?['name'] as String? ?? '',
      payee: (json['payee'] as Map?)?['name'] as String?,
      reference: json['reference_number'] as String?,
      notes: json['notes'] as String?,
      receipt: json['receipt_image_path'] as String?,
      reviewed: json['reviewed_at'] != null,
      reversal: json['reversal_of_id'] != null,
      quote: json['fx_quote']?.toString(),
      reviewedAt: DateTime.tryParse(
        json['reviewed_at']?.toString() ?? '',
      )?.toLocal(),
      reviewNote: json['review_note'] as String?,
    );
  }

  static Map<String, dynamic> listParameters(int branch, ExpenseQuery query) {
    final start = query.date;
    final end = query.dateThrough ?? start;
    final term = PostgrestValue.escapeLike(query.search.trim());
    final direction = query.ascending ? 'asc' : 'desc';
    final order = switch (query.sort) {
      ExpenseSort.date => 'expense_date.$direction',
      ExpenseSort.reference => 'reference_number.$direction.nullslast',
      ExpenseSort.amount => 'currency_id.asc,amount.$direction',
      ExpenseSort.status => 'status.$direction',
    };
    return {
      'select': fields,
      'branch_id': 'eq.$branch',
      'order': '$order,id.desc',
      if (term.isNotEmpty)
        'or': '(reference_number.ilike."*$term*",notes.ilike."*$term*")',
      if (query.categoryId != null)
        'expense_category_id': 'eq.${query.categoryId}',
      if (query.accountId != null)
        'financial_account_id': 'eq.${query.accountId}',
      if (query.unreviewed) 'reviewed_at': 'is.null',
      if (query.unreviewed)
        'status': 'eq.POSTED'
      else if (query.status != null)
        'status': 'eq.${query.status}',
      if (start != null && end != null)
        'and':
            '(expense_date.gte.${DateTime(start.year, start.month, start.day).toUtc().toIso8601String()},'
            'expense_date.lt.${DateTime(end.year, end.month, end.day + 1).toUtc().toIso8601String()})',
    };
  }

  Future<Either<Failure, PaginatedResult<Expense>>> list(
    int branch,
    ExpenseQuery query,
  ) async => (await api.getPaginated(
    endpoint,
    fromJson: decode,
    queryParameters: listParameters(branch, query),
    parser: PaginatedParserPresets.supabase,
    page: query.page,
    limit: query.pageSize,
  )).toEither();

  static Future<List<ExpenseOption>> quickCategories(
    ExpensesRepository repository,
    int branch,
    List<ExpenseOption> categories,
  ) async {
    final active = categories.where((category) => category.active).toList();
    final counted = <(ExpenseOption, int)>[];
    const limit = 5;
    for (var start = 0; start < active.length; start += limit) {
      final results = await Future.wait([
        for (final category in active.skip(start).take(limit))
          repository
              .list(
                branch,
                ExpenseQuery(
                  categoryId: category.id,
                  status: 'POSTED',
                  pageSize: 1,
                ),
              )
              .then(
                (result) => result.fold<int?>(
                  (_) => null,
                  (page) => page.totalIsExact ? page.totalCount : null,
                ),
              ),
      ]);
      if (results.any((count) => count == null)) return [];
      for (var index = 0; index < results.length; index++) {
        final count = results[index]!;
        if (count > 0) counted.add((active[start + index], count));
      }
    }
    counted.sort((a, b) {
      final rank = b.$2.compareTo(a.$2);
      return rank == 0 ? a.$1.id.compareTo(b.$1.id) : rank;
    });
    return [for (final entry in counted.take(limit)) entry.$1];
  }

  Future<Either<Failure, Expense>> detail(int branch, int id) async {
    final result = await api.get<List<Expense>>(
      endpoint,
      queryParameters: {
        'select': fields,
        'branch_id': 'eq.$branch',
        'id': 'eq.$id',
      },
      fromJsonList: (rows) => rows
          .map((row) => decode(Map<String, dynamic>.from(row as Map)))
          .toList(),
    );
    return result.toEither().fold(
      Left.new,
      (rows) =>
          rows.length == 1 ? Right(rows.single) : const Left(NotFoundFailure()),
    );
  }

  Future<Either<Failure, int>> saveDraft(ExpenseDraft draft, {int? id}) async {
    final options = Options(headers: {'Prefer': 'return=representation'});
    int readId(List<dynamic> rows) => (rows.single as Map)['id'] as int;
    final result = id == null
        ? await api.post<int>(
            endpoint,
            data: {...draft.fields, 'status': 'DRAFT'},
            queryParameters: {'select': 'id'},
            options: options,
            fromJsonList: readId,
          )
        : await api.patch<int>(
            endpoint,
            data: draft.fields,
            queryParameters: {
              'select': 'id',
              'id': 'eq.$id',
              'branch_id': 'eq.${draft.branchId}',
              'status': 'eq.DRAFT',
            },
            options: options,
            fromJsonList: readId,
          );
    return result.toEither();
  }

  Future<Either<Failure, Unit>> _rpc(
    String name,
    Map<String, Object?> body,
  ) async => (await api.post<Map<String, dynamic>>(
    AppEndpoint('/rest/v1/rpc/$name'),
    data: body,
    fromJson: (json) => json,
  )).toEither().map((_) => unit);

  Future<Either<Failure, Unit>> post(int id) =>
      _rpc('post_expense', {'p_expense_id': id});
  Future<Either<Failure, Unit>> postForShift(int session, int id) =>
      PosExpenseRemote(api).post(session, id);

  Future<Either<Failure, Unit>> reverse(int id, String reason) =>
      _rpc('reverse_expense', {'p_expense_id': id, 'p_reason': reason});
  Future<Either<Failure, Unit>> attach(int id, String path) =>
      _rpc('attach_expense_receipt', {'p_expense_id': id, 'p_path': path});

  Future<Either<Failure, ExpenseQuote>> quote(
    int branch,
    int currency,
    DateTime date,
  ) async => (await api.post<ExpenseQuote>(
    const AppEndpoint('/rest/v1/rpc/fx_quote'),
    data: {
      'p_currency_id': currency,
      'p_side': 'BOOK',
      'p_branch_id': branch,
      'p_at': date.toUtc().toIso8601String(),
    },
    fromJson: (json) => ExpenseQuote(
      baseCurrencyId: json['base_currency_id'] as int,
      quote: json['quote'].toString(),
      multiplier: json['exchange_rate'].toString(),
    ),
  )).toEither();

  Future<Either<Failure, List<T>>> _all<T>(
    String table,
    Map<String, dynamic> filter,
    T Function(Map<String, dynamic>) decode, {
    Map<String, dynamic>? legacyFilter,
  }) async {
    final rows = <T>[];
    for (var page = 1; ; page++) {
      final result = await api.getPaginated<T>(
        AppEndpoint('/rest/v1/$table'),
        fromJson: decode,
        queryParameters: {...filter, 'order': 'id.asc'},
        parser: PaginatedParserPresets.supabase,
        page: page,
        limit: 100,
      );
      switch (result) {
        case ApiFailure<PaginatedResult<T>>(:final exception):
          if (page == 1 &&
              legacyFilter != null &&
              exception is ApiException &&
              const {'42703', 'PGRST204'}.contains(exception.errorCode)) {
            return _all(table, legacyFilter, decode);
          }
          return result.toEither().map((_) => rows);
        case ApiSuccess<PaginatedResult<T>>(:final data):
          rows.addAll(data.items);
          if (!data.hasNextPage) return Right(List.unmodifiable(rows));
      }
    }
  }

  Future<Either<Failure, ExpenseLookups>> lookups(
    int branch, {
    required bool readParties,
  }) async {
    Map? role(Object? value) => switch (value) {
      Map data => data,
      [final Map data] => data,
      _ => null,
    };
    ExpenseOption option(Map<String, dynamic> j) => ExpenseOption(
      j['id'] as int,
      j['name'] as String,
      currencyId: j['currency_id'] as int?,
      active: j['is_active'] as bool,
      cash: j['type'] == 'CASH',
      payeeKind: ExpensePayeeKind.values
          .where((kind) => kind.name.toUpperCase() == j['payee_kind'])
          .firstOrNull,
      defaultAccountId: j['default_financial_account_id'] as int?,
      customer: role(j['customer']) != null,
      supplier: role(j['supplier'])?['is_active'] == true,
      employee: role(j['employee'])?['is_active'] == true,
    );
    final cats = await _all(
      'expense_categories',
      {'select': 'id,name,is_active,payee_kind,default_financial_account_id'},
      option,
      legacyFilter: {'select': 'id,name,is_active'},
    );
    final accounts = await _all('financial_accounts', {
      'select': 'id,name,is_active,currency_id,type',
      'branch_id': 'eq.$branch',
    }, option);
    final parties = readParties
        ? await _all('parties', {
            'select':
                'id,name,is_active,customer:customers(is_active),supplier:suppliers(is_active),employee:employees(is_active)',
            'is_active': 'eq.true',
          }, option)
        : const Right<Failure, List<ExpenseOption>>([]);
    final currencies = await _all(
      'currencies',
      {'select': 'id,code,decimal_places'},
      (j) => ExpenseCurrency(
        j['id'] as int,
        j['code'] as String,
        j['decimal_places'] as int,
      ),
    );
    return cats.flatMap(
      (c) => accounts.flatMap(
        (a) => parties.flatMap(
          (p) => currencies.map((fx) => ExpenseLookups(c, a, p, fx)),
        ),
      ),
    );
  }
}
