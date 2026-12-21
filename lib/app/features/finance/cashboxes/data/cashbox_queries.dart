import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';

abstract final class CashboxQueries {
  static const referenceFields = 'id,name,code';
  static const fields =
      'id,branch_id,name,code,is_active,branch:branches($referenceFields)';
  static const currencyFilterFields =
      '$fields,cashbox_accounts!inner(id)';
  static const currencyFields =
      'id,cashbox_id,currency_id,is_active,'
      'currency:currencies($referenceFields)';

  static Map<String, Object?> rows(
    CashboxQuery query, {
    int? cashboxId,
  }) {
    final currencies = cashboxId != null;
    final pattern = PostgrestValue.escapeLike(query.search.trim());
    return {
      'select': currencies
          ? (pattern.isEmpty ? currencyFields
              : 'id,cashbox_id,currency_id,is_active,'
                'currency:currencies!inner($referenceFields)')
          : query.currencyId == null ? fields : currencyFilterFields,
      'order': [
        for (final sort in query.sort.criteria)
          (currencies
            ? (sort.field == CashboxSort.name
                ? 'currency(name)' : 'currency(code)')
            : (sort.field == CashboxSort.branch
                ? 'branch(name)' : 'name')) +
          '.${sort.ascending ? 'asc' : 'desc'}.nullslast',
        'id.asc',
      ].join(','),
      if (currencies) 'cashbox_id': 'eq.$cashboxId',
      if (query.active != null) 'is_active': 'eq.${query.active}',
      if (!currencies && query.branchId != null)
        'branch_id': 'eq.${query.branchId}',
      if (!currencies && query.currencyId != null)
        'cashbox_accounts.currency_id': 'eq.${query.currencyId}',
      if (pattern.isNotEmpty)
        (currencies ? 'currency.or' : 'or'):
            '(name.ilike."*$pattern*",code.ilike."*$pattern*")',
    };
  }

  static Map<String, Object?> scope(Cashbox row) => {
    'id': 'eq.${row.id}', 'branch_id': 'eq.${row.draft.branchId}',
  };

  static Map<String, Object?> currencyScope(CashboxCurrency row) => {
    'id': 'eq.${row.id}', 'cashbox_id': 'eq.${row.cashboxId}',
    'currency_id': 'eq.${row.currencyId}',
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

