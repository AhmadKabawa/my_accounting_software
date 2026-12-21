import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';

abstract final class PartyQueries {
  static const partyFields =
      'id,code,party_type,name,phone,whatsapp,email,address,is_active,updated_at';
  static const referenceFields = 'id,name,code';
  static const invoiceFields = 'id,invoice_number,invoice_date';
  static const addressFields =
      'id,customer_id,label,city,address,phone,is_default';
  static const noteFields =
      'id,supplier_id,purchase_invoice_id,type,note,status,created_at,'
      'resolved_at,invoice:purchase_invoices($invoiceFields)';
  static const balanceFields =
      'party_id,currency_id,currency_code,total_debit,total_credit,balance';

  static String roleFields(PartyKind kind) {
    final specific = kind == PartyKind.supplier
        ? 'supplier_code,company_name,payment_terms_days,default_currency_id,'
          'currency:currencies($referenceFields)'
        : 'customer_code,credit_limit,credit_limit_currency_id,'
          'default_price_list_id,currency:currencies($referenceFields),'
          'price_list:price_lists($referenceFields)';
    return 'id,party_id,is_active,updated_at,$specific,party:parties($partyFields)';
  }

  static Map<String, Object?> roles(
    PartyKind kind, PartyQuery query, {int? id, int? partyId}
  ) {
    final pattern = PostgrestValue.escapeLike(query.search.trim());
    final selectedPartyId = partyId ?? query.partyFilter?.id;
    final code = kind == PartyKind.supplier
        ? 'supplier_code' : 'customer_code';
    final order = [
      for (final sort in query.sort.criteria)
        '${sort.field == PartySort.partyName ? 'party(name)' : code}.'
        '${sort.ascending ? 'asc' : 'desc'}.nullslast',
      'id.asc',
    ].join(',');
    return {
      'select': roleFields(kind) +
          (pattern.isEmpty ? '' : ',party_match:parties()'),
      'order': order,
      if (pattern.isNotEmpty) ...{
        'party_match.or':
            '(phone.ilike."*$pattern*",name.ilike."*$pattern*")',
        'or': '(party_match.not.is.null,$code.ilike."*$pattern*"'
            '${kind == PartyKind.supplier ? ',company_name.ilike."*$pattern*"' : ''})',
      },
      if (query.active != null) 'is_active': 'eq.${query.active}',
      if (id != null) 'id': 'eq.$id',
      if (selectedPartyId != null)
        'party_id': 'eq.$selectedPartyId',
    };
  }

  static Map<String, Object?> parties(String search, {int? id}) {
    final value = PostgrestValue.escapeLike(search.trim());
    return {
      'select': partyFields,
      'order': 'name.asc,id.asc',
      if (id != null) 'id': 'eq.$id',
      if (id == null) 'is_active': 'eq.true',
      if (value.isNotEmpty)
        'or': '(phone.ilike."*$value*",name.ilike."*$value*")',
    };
  }

  static Map<String, Object?> references(
    PartyReferenceKind kind, String search, {int? supplierId}
  ) {
    final value = PostgrestValue.escapeLike(search.trim());
    if (kind == PartyReferenceKind.invoice) {
      if (supplierId == null || supplierId <= 0) {
        throw ArgumentError('Supplier scope required');
      }
      return {
        'select': invoiceFields,
        'supplier_id': 'eq.$supplierId',
        'order': 'invoice_date.desc,id.desc',
        if (value.isNotEmpty) 'invoice_number': 'ilike."*$value*"',
      };
    }
    return {
      'select': referenceFields,
      'is_active': 'eq.true',
      'order': 'name.asc,id.asc',
      if (value.isNotEmpty)
        'or': '(name.ilike."*$value*",code.ilike."*$value*")',
    };
  }
}
