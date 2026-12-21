import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/domain/party_children.dart';

abstract final class PartyMapping {
  static PartyIdentity party(Map<String, Object?> json) => PartyIdentity(
    id: json['id'] as int,
    code: json['code'] as String?,
    updatedAt: json['updated_at'] as String?,
    active: json['is_active'] as bool,
    draft: PartyDraft(
      type: PartyType.parse(json['party_type'] as String),
      name: json['name'] as String,
      phone: json['phone'] as String?,
      whatsapp: json['whatsapp'] as String?,
      email: json['email'] as String?,
      address: json['address'] as String?,
    ),
  );

  static PartyRole role(PartyKind kind, Map<String, Object?> json) {
    final supplier = kind == PartyKind.supplier;
    final identity = json['party'];
    final raw = json['credit_limit'];
    final creditCurrency = json['credit_limit_currency_id'] as int?;
    return PartyRole(
      id: json['id'] as int,
      partyId: json['party_id'] as int,
      updatedAt: json['updated_at'] as String?,
      active: json['is_active'] as bool,
      party: identity is Map<String, Object?> ? party(identity) : null,
      currency: embeddedReference(json['currency']),
      priceList: supplier ? null : embeddedReference(json['price_list']),
      draft: PartyRoleDraft(
        kind: kind,
        code: json[supplier ? 'supplier_code' : 'customer_code'] as String?,
        company: json['company_name'] as String?,
        terms: json['payment_terms_days'] as int?,
        defaultCurrencyId: json['default_currency_id'] as int?,
        creditLimit: raw == null ? null : Money.fromRaw(raw, creditCurrency!),
        defaultPriceListId: supplier ? null : json['default_price_list_id'] as int?,
      ),
    );
  }

  static PartyReference reference(Map<String, Object?> json) =>
      PartyReference(
        id: json['id'] as int,
        label: json['name'] as String,
        code: json['code'] as String?,
      );

  static PartyReference invoice(Map<String, Object?> json) =>
      PartyReference(
        id: json['id'] as int,
        label: json['invoice_number'] as String? ?? json['id'].toString(),
        code: json['invoice_date'] as String?,
      );

  static PartyReference? embeddedReference(Object? raw) =>
      raw is Map<String, Object?> ? reference(raw) : null;

  static PartyBalance balance(Map<String, Object?> json) {
    final id = json['currency_id'] as int;
    return PartyBalance(
      partyId: json['party_id'] as int,
      currencyCode: json['currency_code'] as String,
      balance: Money.fromRaw(json['balance'], id),
      debit: Money.fromRaw(json['total_debit'], id),
      credit: Money.fromRaw(json['total_credit'], id),
    );
  }

  static CustomerAddress address(Map<String, Object?> json) =>
      CustomerAddress(
        id: json['id'] as int,
        customerId: json['customer_id'] as int,
        draft: CustomerAddressDraft(
          address: json['address'] as String,
          label: json['label'] as String?,
          city: json['city'] as String?,
          phone: json['phone'] as String?,
          isDefault: json['is_default'] as bool,
        ),
      );

  static SupplierNote note(Map<String, Object?> json) {
    final embedded = json['invoice'];
    final resolved = json['resolved_at'] as String?;
    return SupplierNote(
      id: json['id'] as int,
      supplierId: json['supplier_id'] as int,
      draft: SupplierNoteDraft(
        type: SupplierNoteType.parse(json['type'] as String),
        note: json['note'] as String,
        invoiceId: json['purchase_invoice_id'] as int?,
      ),
      status: SupplierNoteStatus.parse(json['status'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
      resolvedAt: resolved == null ? null : DateTime.parse(resolved),
      invoice: embedded is Map<String, Object?> ? invoice(embedded) : null,
    );
  }

  static Map<String, Object?> partyBody(PartyDraft draft) => {
    'party_type': draft.type.code,
    'name': draft.name.trim(),
    'phone': PostgrestValue.nullableTrim(draft.phone),
    'whatsapp': PostgrestValue.nullableTrim(draft.whatsapp),
    'email': PostgrestValue.nullableTrim(draft.email),
    'address': PostgrestValue.nullableTrim(draft.address),
  };

  static Map<String, Object?> roleBody(PartyRoleDraft draft) =>
      draft.kind == PartyKind.supplier
      ? {
          'supplier_code': PostgrestValue.nullableTrim(draft.code),
          'company_name': PostgrestValue.nullableTrim(draft.company),
          'payment_terms_days': draft.terms ?? 0,
          'default_currency_id': draft.defaultCurrencyId,
        }
      : {
          'customer_code': PostgrestValue.nullableTrim(draft.code),
          'credit_limit': draft.creditLimit?.toPlainString(),
          'credit_limit_currency_id': draft.creditLimit?.currencyId,
          'default_price_list_id': draft.defaultPriceListId,
        };

  static Map<String, Object?> addressBody(CustomerAddressDraft draft) => {
    'address': draft.address.trim(),
    'label': PostgrestValue.nullableTrim(draft.label),
    'city': PostgrestValue.nullableTrim(draft.city),
    'phone': PostgrestValue.nullableTrim(draft.phone),
    'is_default': draft.isDefault,
  };

  static Map<String, Object?> noteBody(SupplierNoteDraft draft) => {
    'type': draft.type.code,
    'note': draft.note.trim(),
    'purchase_invoice_id': draft.invoiceId,
  };

  static Map<String, Object?> noteStatusBody(
    SupplierNoteStatus status, DateTime now,
  ) => {
    'status': status.code,
    'resolved_at': status == SupplierNoteStatus.resolved
        ? now.toUtc().toIso8601String() : null,
  };
}
