import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_models.dart';

abstract final class BalanceQueries {
  static const partyFields =
      'party_id,party_name,party_type,currency_id,currency_code,'
      'total_debit:total_debit::text,total_credit:total_credit::text,'
      'balance:balance::text,last_entry_date';
  static const accountFields =
      'financial_account_id,name,type,branch_id,currency_id,currency_code,'
      'total_in:total_in::text,total_out:total_out::text,'
      'balance:balance::text,last_transaction_date,is_active';

  static bool branchProjection(BalanceQuery query) =>
      query.tab != BalanceTab.accounts && query.branchId != null;

  static Map<String, Object?> rows(BalanceQuery query) {
    final account = query.tab == BalanceTab.accounts;
    final branch = branchProjection(query);
    final name = account ? 'name' : 'party_name';
    final id = account ? 'financial_account_id' : 'party_id';
    final pattern = PostgrestValue.escapeLike(query.search.trim());
    return {
      'select': account ? accountFields :
          '$partyFields${branch ? ',branch_id' : ',is_customer,is_supplier'}',
      'order': [
        '${query.sort == BalanceSort.name ? name : 'currency_code'}.'
            '${query.ascending ? 'asc' : 'desc'}.nullslast',
        '$id.asc', 'currency_id.asc',
        if (branch || account) 'branch_id.asc.nullslast',
      ].join(','),
      if (!account && !branch)
        (query.tab == BalanceTab.customers ? 'is_customer' : 'is_supplier'): 'eq.true',
      if (query.branchId != null)
        'branch_id': query.branchId == 0 ? 'is.null' : 'eq.${query.branchId}',
      if (query.currencyId != null) 'currency_id': 'eq.${query.currencyId}',
      if (pattern.isNotEmpty) name: 'ilike."*$pattern*"',
    };
  }
}
