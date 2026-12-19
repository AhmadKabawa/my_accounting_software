import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_account_models.dart';

abstract final class FinancialAccountMapping {
  static FinancialReference reference(Map<String, Object?> json) =>
      FinancialReference(
        id: json['id'] as int,
        name: json['name'] as String,
        code: json['code'] as String?,
      );
  static FinancialReference? _embedded(Object? value) =>
      value is Map<String, Object?> ? reference(value) : null;

  static FinancialSource source(
    FinancialAccountType type,
    Map<String, Object?> json,
  ) {
    final c = type == FinancialAccountType.cash;
    final cashbox = c ? json['cashbox'] as Map<String, Object?> : null;
    return FinancialSource(
      id: json['id'] as int,
      type: type,
      name: c ? cashbox!['name'] as String : json['account_name'] as String,
      code: c ? cashbox!['code'] as String : json['account_number'] as String?,
      currencyId: json['currency_id'] as int,
      branchId: c ? cashbox!['branch_id'] as int : json['branch_id'] as int?,
      currency: _embedded(json['currency']),
      branch: _embedded(c ? cashbox!['branch'] : json['branch']),
    );
  }

  static FinancialAccount account(Map<String, Object?> json) {
    final type = FinancialAccountType.parse(json['type'] as String);
    final key = type == FinancialAccountType.cash
        ? 'cashbox_account_id' : 'bank_account_id';
    final id = json[key] as int;
    final src = json[type == FinancialAccountType.cash
        ? 'cash_source' : 'bank_source'];
    final name = src is Map<String, Object?>
        ? (src['account_name'] as String? ??
            (src['cashbox'] is Map<String, Object?>
                ? (src['cashbox'] as Map<String, Object?>)['name'] as String?
                : null))
        : null;
    return FinancialAccount(
      id: json['id'] as int,
      active: json['is_active'] as bool,
      glAccount: _embedded(json['gl_account']),
      draft: FinancialAccountDraft(
        name: json['name'] as String,
        glAccountId: json['gl_account_id'] as int?,
        source: FinancialSource(
          id: id,
          type: type,
          name: name ?? '',
          currencyId: json['currency_id'] as int,
          branchId: json['branch_id'] as int?,
          currency: _embedded(json['currency']),
          branch: _embedded(json['branch']),
        ),
      ),
    );
  }

  static FinancialAccountBalance balance(Map<String, Object?> json) {
    final currency = json['currency_id'] as int;
    return FinancialAccountBalance(
      accountId: json['financial_account_id'] as int,
      balance: Money.fromRaw(json['balance'], currency),
      currencyCode: json['currency_code'] as String,
      totalIn: Money.fromRaw(json['total_in'], currency),
      totalOut: Money.fromRaw(json['total_out'], currency),
    );
  }

  static Map<String, Object?> body(
    FinancialAccountDraft draft, {
    required bool create,
  }) => {
    'name': draft.name.trim(),
    'gl_account_id': draft.glAccountId,
    if (create) ...{
      'type': draft.source.type.code,
      'currency_id': draft.source.currencyId,
      'branch_id': draft.source.branchId,
      'cashbox_account_id': draft.source.type == FinancialAccountType.cash
          ? draft.source.id : null,
      'bank_account_id': draft.source.type == FinancialAccountType.bank
          ? draft.source.id : null,
    },
  };
}

