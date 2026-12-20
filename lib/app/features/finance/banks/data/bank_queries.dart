import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';

abstract final class BankQueries {
  static const bankFields = 'id,name,code,is_active';
  static const referenceFields = 'id,name,code';
  static const accountFields =
      'id,bank_id,branch_id,currency_id,account_name,account_number,'
      'is_active,branch:branches($referenceFields),'
      'currency:currencies($referenceFields)';

  static Map<String, Object?> rows(
    BankQuery query, {
    int? bankId,
    int? id,
  }) {
    final account = bankId != null;
    final name = account ? 'account_name' : 'name';
    final code = account ? 'account_number' : 'code';
    final pattern = PostgrestValue.escapeLike(query.search.trim());
    return {
      'select': account ? accountFields : bankFields,
      'order': [
        for (final sort in query.sort.criteria)
          '${switch (sort.field) {
            BankSort.name => name,
            BankSort.code => code,
            BankSort.currency => 'currency.code',
          }}.${sort.ascending ? 'asc' : 'desc'}.nullslast',
        'id.asc',
      ].join(','),
      if (account) 'bank_id': 'eq.$bankId',
      if (id != null) 'id': 'eq.$id',
      if (query.active != null) 'is_active': 'eq.${query.active}',
      if (account && query.currencyId != null)
        'currency_id': 'eq.${query.currencyId}',
      if (pattern.isNotEmpty)
        'or': '($name.ilike."*$pattern*",$code.ilike."*$pattern*")',
    };
  }

  static Map<String, Object?> accountScope(BankAccount row) => {
    'id': 'eq.${row.id}',
    'bank_id': 'eq.${row.draft.bankId}',
    'currency_id': 'eq.${row.draft.currencyId}',
    'branch_id': row.draft.branchId == null
        ? 'is.null'
        : 'eq.${row.draft.branchId}',
  };

  static Map<String, Object?> references(
    String search, {
    List<int>? branchIds,
  }) {
    final pattern = PostgrestValue.escapeLike(search.trim());
    return {
      'select': referenceFields,
      'is_active': 'eq.true',
      'order': 'name.asc,id.asc',
      if (branchIds != null) 'id': 'in.(${branchIds.join(',')})',
      if (pattern.isNotEmpty)
        'or': '(name.ilike."*$pattern*",code.ilike."*$pattern*")',
    };
  }
}
