import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_account_models.dart';

abstract final class FinancialAccountQueries {
  static const ref = 'id,name,code';
  static const fields =
      'id,name,type,currency_id,branch_id,cashbox_account_id,bank_account_id,'
      'gl_account_id,is_active,currency:currencies($ref),'
      'branch:branches($ref),gl_account:gl_accounts($ref),'
      'cash_source:cashbox_accounts(cashbox:cashboxes(name)),'
      'bank_source:bank_accounts(account_name)';
  static const balanceFields =
      'financial_account_id,currency_id,currency_code,balance,total_in,total_out';

  static Map<String, Object?> accounts(FinancialAccountQuery query) {
    final pattern = PostgrestValue.escapeLike(query.search.trim());
    return {
      'select': fields,
      'order': [
        for (final sort in query.sort.criteria)
          '${sort.field.name}.${sort.ascending ? 'asc' : 'desc'}',
        'id.asc',
      ].join(','),
      if (query.active != null) 'is_active': 'eq.${query.active}',
      if (query.type != null) 'type': 'eq.${query.type!.code}',
      if (pattern.isNotEmpty) 'name': 'ilike."*$pattern*"',
    };
  }

  static Map<String, Object?> sourceScope(FinancialAccount row) {
    final source = row.draft.source;
    return {
      'id': 'eq.${row.id}',
      'type': 'eq.${source.type.code}',
      'currency_id': 'eq.${source.currencyId}',
      'branch_id': source.branchId == null
          ? 'is.null' : 'eq.${source.branchId}',
      (source.type == FinancialAccountType.cash
          ? 'cashbox_account_id' : 'bank_account_id'): 'eq.${source.id}',
    };
  }

  static Map<String, Object?> sources(
    FinancialAccountType type,
    String search,
    List<int>? branchIds, {
    int? id,
  }) {
    final cash = type == FinancialAccountType.cash;
    final pattern = PostgrestValue.escapeLike(search.trim());
    return {
      'select': cash
        ? 'id,currency_id,currency:currencies!inner($ref),'
          'cashbox:cashboxes!inner(id,name,code,branch_id,branch:branches($ref))'
        : 'id,account_name,account_number,branch_id,currency_id,'
          'currency:currencies!inner($ref),branch:branches($ref),'
          'bank:banks!inner(id)',
      'is_active': 'eq.true',
      'currency.is_active': 'eq.true',
      if (id != null) 'id': 'eq.$id',
      if (cash) ...{
        'cashbox.is_active': 'eq.true',
        if (branchIds != null)
          'cashbox.branch_id': 'in.(${branchIds.join(',')})',
        if (pattern.isNotEmpty)
          'cashbox.or': '(name.ilike."*$pattern*",code.ilike."*$pattern*")',
      } else ...{
        'bank.is_active': 'eq.true',
        if (branchIds != null && branchIds.isEmpty) 'branch_id': 'is.null',
        if (branchIds != null && branchIds.isNotEmpty)
          'or': '(branch_id.is.null,branch_id.in.(${branchIds.join(',')}))',
        if (pattern.isNotEmpty)
          'and': '(or(account_name.ilike."*$pattern*",'
              'account_number.ilike."*$pattern*"))',
      },
      'order': cash ? 'cashbox(name).asc,id.asc' : 'account_name.asc,id.asc',
    };
  }

  static Map<String, Object?> glAccounts(String search, {int? id}) {
    final pattern = PostgrestValue.escapeLike(search.trim());
    return {
      'select': ref,
      'is_active': 'eq.true',
      'is_postable': 'eq.true',
      if (id != null) 'id': 'eq.$id',
      if (pattern.isNotEmpty)
        'or': '(name.ilike."*$pattern*",code.ilike."*$pattern*")',
      'order': 'code.asc,id.asc',
    };
  }
}

