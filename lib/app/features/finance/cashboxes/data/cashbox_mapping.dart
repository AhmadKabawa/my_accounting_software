import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';

abstract final class CashboxMapping {
  static CashboxReference reference(Map<String, Object?> json) =>
      CashboxReference(
        id: json['id'] as int,
        name: json['name'] as String,
        code: json['code'] as String?,
      );

  static CashboxReference? _embedded(Object? json) =>
      json is Map<String, Object?> ? reference(json) : null;

  static Cashbox cashbox(Map<String, Object?> json) => Cashbox(
    id: json['id'] as int,
    active: json['is_active'] as bool,
    branch: _embedded(json['branch']),
    draft: CashboxDraft(
      branchId: json['branch_id'] as int,
      name: json['name'] as String,
      code: json['code'] as String,
    ),
  );

  static CashboxCurrency currency(Map<String, Object?> json) =>
      CashboxCurrency(
        id: json['id'] as int,
        cashboxId: json['cashbox_id'] as int,
        currencyId: json['currency_id'] as int,
        active: json['is_active'] as bool,
        currency: _embedded(json['currency']),
      );

  static Map<String, Object?> body(
    CashboxDraft draft, {
    required bool create,
  }) => {
    if (create) 'branch_id': draft.branchId,
    'name': draft.name.trim(),
    'code': draft.code.trim(),
  };
}

