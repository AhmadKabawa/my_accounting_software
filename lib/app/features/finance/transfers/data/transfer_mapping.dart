import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/money_transfer.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_draft.dart';

abstract final class TransferMapping {
  static const accountFields =
      'id,name,currency_id,branch_id,is_active,gl_account_id,'
      'currency:currencies(code,decimal_places)';
  static const fields =
      'id,uuid,from_account_id,to_account_id,from_amount,to_amount,exchange_rate,'
      'transfer_date,status,related_party_id,notes,reversal_of_id,updated_at,'
      'source:financial_accounts!from_account_id($accountFields),'
      'destination:financial_accounts!to_account_id($accountFields),'
      'party:parties(name)';

  static TransferAccount decodeAccount(Map<String, dynamic> json) {
    final currency = json['currency'] as Map<String, dynamic>;
    return TransferAccount(
      id: json['id'] as int,
      name: json['name'] as String,
      branchId: json['branch_id'] as int?,
      currencyId: json['currency_id'] as int,
      currencyCode: currency['code'] as String,
      decimalPlaces: currency['decimal_places'] as int,
      glAccountId: json['gl_account_id'] as int?,
      active: json['is_active'] as bool,
    );
  }

  static TransferLeg _leg(Map<String, dynamic> json, String side, String key) {
    final account = json[key];
    return TransferLeg(
      json['${side}_account_id'] as int,
      Decimal.parse(json['${side}_amount'].toString()),
      account is Map<String, dynamic> && account['currency'] is Map
          ? decodeAccount(account)
          : null,
    );
  }

  static MoneyTransfer decode(Map<String, dynamic> json) => MoneyTransfer(
    id: json['id'] as int,
    from: _leg(json, 'from', 'source'),
    to: _leg(json, 'to', 'destination'),
    date: DateTime.parse(json['transfer_date'] as String),
    status: TransferStatus.parse(json['status'] as String),
    uuid: json['uuid'] as String?,
    updatedAt: json['updated_at'] as String,
    exchangeRate: json['exchange_rate'] == null
        ? null
        : Decimal.parse(json['exchange_rate'].toString()),
    partyId: json['related_party_id'] as int?,
    partyName: (json['party'] as Map?)?['name'] as String?,
    notes: json['notes'] as String?,
    reversalOfId: json['reversal_of_id'] as int?,
  );

  static Map<String, Object?> listParameters(TransferQuery q) {
    final term = PostgrestValue.escapeLike(q.search.trim());
    final id = int.tryParse(q.search.trim());
    final direction = q.ascending ? 'asc' : 'desc';
    final order = q.sort == TransferSort.date ? 'transfer_date' : 'from_amount';
    final first = q.start ?? q.end;
    final last = q.end ?? q.start;
    return {
      'select': fields,
      'order': '$order.$direction,id.asc',
      if (term.isNotEmpty)
        'or': '(notes.ilike."*$term*"${id == null ? '' : ',id.eq.$id'})',
      if (q.status != null) 'status': 'eq.${q.status!.code}',
      if (q.fromAccount != null) 'from_account_id': 'eq.${q.fromAccount}',
      if (q.toAccount != null) 'to_account_id': 'eq.${q.toAccount}',
      if (first != null && last != null)
        'and': '(transfer_date.gte.${DateTime(first.year, first.month, first.day).toUtc().toIso8601String()},'
            'transfer_date.lt.${DateTime(last.year, last.month, last.day + 1).toUtc().toIso8601String()})',
    };
  }

  static Map<String, Object?> draftBody(TransferDraft draft, {required bool create}) => {
    'from_account_id': draft.fromAccount.id,
    'to_account_id': draft.toAccount.id,
    'from_amount': draft.sent.toPlainString(),
    'to_amount': draft.received.toPlainString(),
    // Derived in SQL #53 for both currency cases.
    'exchange_rate': null,
    'transfer_date': draft.date.toUtc().toIso8601String(),
    'related_party_id': draft.partyId,
    'notes': PostgrestValue.nullableTrim(draft.notes),
    if (create) 'status': 'DRAFT',
  };

  static TransferAccount withBalance(TransferAccount account, Object? balance) =>
      TransferAccount(
        id: account.id,
        name: account.name,
        currencyId: account.currencyId,
        currencyCode: account.currencyCode,
        decimalPlaces: account.decimalPlaces,
        active: account.active,
        branchId: account.branchId,
        glAccountId: account.glAccountId,
        balance: balance == null ? null : Money.fromRaw(balance, account.currencyId),
      );
}
