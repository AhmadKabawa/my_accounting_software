import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_models.dart';

abstract final class BalanceMapping {
  static BalanceRow row(Map<String, Object?> json, BalanceTab tab) {
    final account = tab == BalanceTab.accounts;
    final currencyId = json['currency_id'] as int;
    Money? money(String key) =>
        json[key] == null ? null : Money.fromRaw(json[key], currencyId);
    final date = json[account ? 'last_transaction_date' : 'last_entry_date'] as String?;
    return BalanceRow(
      id: json[account ? 'financial_account_id' : 'party_id'] as int,
      name: json[account ? 'name' : 'party_name'] as String?,
      type: json[account ? 'type' : 'party_type'] as String?,
      isAccount: account, currencyId: currencyId,
      currencyCode: json['currency_code'] as String?,
      branchId: json['branch_id'] as int?,
      incoming: money(account ? 'total_in' : 'total_debit'),
      outgoing: money(account ? 'total_out' : 'total_credit'),
      net: money('balance'),
      lastDate: date == null ? null : DateTime.parse(date),
      active: account ? json['is_active'] as bool? : null,
    );
  }
}
