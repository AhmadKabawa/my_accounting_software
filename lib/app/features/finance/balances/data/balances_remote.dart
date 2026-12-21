import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/balances/data/balance_mapping.dart';
import 'package:accounting_software/app/features/finance/balances/data/balance_queries.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_models.dart';

class BalancesRemote {
  const BalancesRemote(this.api);
  final IApiClient api;

  Future<ApiResult<PaginatedResult<BalanceRow>>> read(BalanceQuery query) =>
      api.getPaginated<BalanceRow>(
        query.tab == BalanceTab.accounts
            ? const AppEndpoint('/rest/v1/v_financial_account_balances')
            : BalanceQueries.branchProjection(query)
                ? const AppEndpoint('/rest/v1/v_party_balances_by_branch')
                : const AppEndpoint('/rest/v1/v_party_balances'),
        fromJson: (json) => BalanceMapping.row(json, query.tab),
        parser: PaginatedParserPresets.supabase,
        queryParameters: BalanceQueries.rows(query),
        page: query.page, limit: query.pageSize,
      );

  /// The branch projection does not expose role flags. Check role membership
  /// from the documented role tables for each bounded server page.
  Future<ApiResult<PaginatedResult<int>>> roleIds(
    BalanceTab tab, Set<int> ids, int page,
  ) => api.getPaginated<int>(
    tab == BalanceTab.customers
        ? const AppEndpoint('/rest/v1/customers')
        : const AppEndpoint('/rest/v1/suppliers'),
    fromJson: (json) => json['party_id'] as int,
    parser: PaginatedParserPresets.supabase,
    queryParameters: {
      'select': 'party_id',
      'party_id': 'in.(${ids.join(',')})',
      'order': 'party_id.asc',
    },
    page: page, limit: 100,
  );
}
