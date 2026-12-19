import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';

abstract final class BankMapping {
  static Bank bank(Map<String, Object?> json) => Bank(
    id: json['id'] as int,
    draft: BankDraft(
      name: json['name'] as String,
      code: json['code'] as String?,
    ),
    active: json['is_active'] as bool,
  );

  static BankReference reference(Map<String, Object?> json) =>
      BankReference(
        id: json['id'] as int,
        name: json['name'] as String,
        code: json['code'] as String?,
      );

  static BankReference? _embedded(Object? value) =>
      value is Map<String, Object?> ? reference(value) : null;

  static BankAccount account(Map<String, Object?> json) => BankAccount(
    id: json['id'] as int,
    draft: BankAccountDraft(
      bankId: json['bank_id'] as int,
      currencyId: json['currency_id'] as int,
      name: json['account_name'] as String,
      branchId: json['branch_id'] as int?,
      number: json['account_number'] as String?,
    ),
    active: json['is_active'] as bool,
    branch: _embedded(json['branch']),
    currency: _embedded(json['currency']),
  );

  static Map<String, Object?> bankBody(BankDraft draft) => {
    'name': draft.name.trim(),
    'code': PostgrestValue.nullableTrim(draft.code),
  };

  static Map<String, Object?> accountBody(
    BankAccountDraft draft, {
    required bool create,
  }) => {
    if (create) ...{
      'bank_id': draft.bankId,
      'currency_id': draft.currencyId,
      'branch_id': draft.branchId,
    },
    'account_name': draft.name.trim(),
    'account_number': PostgrestValue.nullableTrim(draft.number),
  };
}

