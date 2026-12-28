import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import '../domain/accounting_models.dart';

class AccountingRemote {
  AccountingRemote(this.api);
  final IApiClient api;

  static const accounts = AppEndpoint('/rest/v1/gl_accounts');
  static const mappings = AppEndpoint('/rest/v1/gl_account_mappings');
  static const balances = AppEndpoint('/rest/v1/v_account_balances');
  static const currencies = AppEndpoint('/rest/v1/currencies');
  static const accountFields =
      'id,parent_id,code,name,account_type,normal_balance,is_postable,is_system,is_active,updated_at';
  static const mappingFields = 'mapping_key,branch_id,gl_account_id,updated_at';

  GlAccount decodeAccount(Map<String, dynamic> row) => GlAccount(
    id: row['id'] as int,
    parentId: row['parent_id'] as int?,
    code: row['code'] as String,
    name: row['name'] as String,
    type: AccountType.values.byName((row['account_type'] as String).toLowerCase()),
    normalBalance: NormalBalance.values.byName(
      (row['normal_balance'] as String).toLowerCase(),
    ),
    postable: row['is_postable'] as bool,
    system: row['is_system'] as bool,
    active: row['is_active'] as bool,
    updatedAt: row['updated_at'] as String?,
  );

  AccountMapping decodeMapping(Map<String, dynamic> row) => AccountMapping(
    row['mapping_key'] as String,
    row['branch_id'] as int?,
    row['gl_account_id'] as int,
    updatedAt: row['updated_at'] as String?,
  );

  AccountBalance decodeBalance(Map<String, dynamic> row) => AccountBalance(
    row['gl_account_id'] as int,
    Decimal.parse(row['debit_base'].toString()),
    Decimal.parse(row['credit_base'].toString()),
    Decimal.parse(row['balance_base'].toString()),
  );

  Future<ApiResult<List<T>>> _all<T>(
    AppEndpoint endpoint,
    String select,
    String order,
    T Function(Map<String, dynamic>) decode,
  ) async {
    final results = <T>[];
    var page = 1;
    while (true) {
      final response = await api.getPaginated<T>(
        endpoint,
        fromJson: decode,
        queryParameters: {'select': select, 'order': order},
        parser: PaginatedParserPresets.supabase,
        page: page,
        limit: 100,
      );
      if (response is ApiFailure<PaginatedResult<T>>) {
        return ApiFailure<List<T>>(response.exception);
      }
      final data = (response as ApiSuccess<PaginatedResult<T>>).data;
      if (!data.totalIsExact) {
        return ApiFailure<List<T>>(ApiException.unknown());
      }
      results.addAll(data.items);
      if (!data.hasNextPage) return ApiSuccess(List.unmodifiable(results));
      page++;
    }
  }

  Future<ApiResult<List<GlAccount>>> readAccounts() =>
      _all(accounts, accountFields, 'code.asc,id.asc', decodeAccount);

  Future<ApiResult<List<AccountMapping>>> readMappings() =>
      _all(mappings, mappingFields, 'mapping_key.asc,branch_id.asc,id.asc', decodeMapping);

  Future<ApiResult<List<AccountBalance>>> readBalances() =>
      _all(balances, 'gl_account_id,debit_base,credit_base,balance_base',
        'gl_account_id.asc', decodeBalance);

  Future<ApiResult<PaginatedResult<int>>> countAccounts([String? flag]) =>
      api.getPaginated<int>(
        accounts,
        fromJson: (row) => row['id'] as int,
        queryParameters: {
          'select': 'id',
          if (flag != null) flag: 'eq.true',
          'order': 'id.asc',
        },
        parser: PaginatedParserPresets.supabase,
        page: 1,
        limit: 1,
      );

  Future<ApiResult<CurrencyDisplay?>> baseCurrency() => api.get(
    currencies,
    queryParameters: {
      'select': 'id,code,decimal_places,rounding_method',
      'is_base': 'eq.true',
    },
    fromJsonList: (rows) {
      if (rows.length != 1) return null;
      final row = rows.single as Map;
      return CurrencyDisplay(
        currencyId: row['id'] as int,
        decimalPlaces: row['decimal_places'] as int,
        label: row['code'] as String,
        roundingMethod: MoneyRoundingMethod.fromCode(row['rounding_method'] as String),
      );
    },
  );

  Future<ApiResult<GlAccount?>> save(AccountDraft draft, GlAccount? original) {
    final data = {
      if (original?.system != true) ...{
        'parent_id': draft.parentId,
        'code': draft.code.trim(),
        'account_type': draft.type.name.toUpperCase(),
        'normal_balance': draft.normalBalance.name.toUpperCase(),
      },
      'name': draft.name.trim(),
      'is_postable': draft.postable,
      'is_active': draft.active,
    };
    final options = Options(headers: {'Prefer': 'return=representation'});
    GlAccount decode(List<dynamic> rows) =>
        PostgrestValue.single(rows, decodeAccount, what: 'GL account');
    if (original == null) {
      return api.post(accounts, data: data, options: options,
          queryParameters: {'select': accountFields}, fromJsonList: decode);
    }
    final version = original.updatedAt;
    if (version == null || version.isEmpty) {
      return Future.value(const ApiSuccess(null));
    }
    return api.patch(
      accounts,
      data: data,
      options: options,
      queryParameters: {
        'select': accountFields,
        'id': 'eq.${original.id}',
        'updated_at': 'eq.$version',
      },
      fromJsonList: (rows) => rows.isEmpty ? null : decode(rows),
    );
  }

  Map<String, String> _mappingScope(AccountMapping mapping) => {
    'mapping_key': 'eq."${PostgrestValue.escapeFilter(mapping.key)}"',
    'branch_id': mapping.branchId == null ? 'is.null' : 'eq.${mapping.branchId}',
  };

  Future<ApiResult<AccountMapping?>> upsert(
    AccountMapping mapping, {
    AccountMapping? original,
  }) {
    final options = Options(headers: {'Prefer': 'return=representation'});
    AccountMapping decode(List<dynamic> rows) =>
        PostgrestValue.single(rows, decodeMapping, what: 'GL mapping');
    if (original == null) {
      return api.post(
        mappings,
        data: {
          'mapping_key': mapping.key,
          'branch_id': mapping.branchId,
          'gl_account_id': mapping.accountId,
        },
        queryParameters: {'select': mappingFields},
        options: options,
        fromJsonList: decode,
      );
    }
    final version = original.updatedAt;
    if (version == null || version.isEmpty ||
        original.key != mapping.key || original.branchId != mapping.branchId) {
      return Future.value(const ApiSuccess(null));
    }
    return api.patch(
      mappings,
      data: {'gl_account_id': mapping.accountId},
      queryParameters: {
        ..._mappingScope(original),
        'updated_at': 'eq.$version',
        'select': mappingFields,
      },
      options: options,
      fromJsonList: (rows) => rows.isEmpty ? null : decode(rows),
    );
  }

  Future<ApiResult<bool>> deleteOverride(AccountMapping mapping) async {
    final version = mapping.updatedAt;
    if (version == null || version.isEmpty) return const ApiSuccess(false);
    final scope = _mappingScope(mapping);
    final deleted = await api.delete(
      mappings,
      queryParameters: {...scope, 'updated_at': 'eq.$version'},
    );
    if (deleted case ApiFailure<Unit>(:final exception)) {
      return ApiFailure(exception);
    }
    // The existing delete client returns Unit, including when a filter matched
    // no rows. Verify that there is no override left for this key and branch.
    return api.get(
      mappings,
      queryParameters: {...scope, 'select': 'mapping_key', 'limit': '1'},
      fromJsonList: (rows) => rows.isEmpty,
    );
  }
}
