import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';

class PartyEditorFields {
  PartyEditorFields(PartyKind kind, PartyRole? row)
      : type = row?.party?.draft.type ?? PartyType.person,
        name = TextEditingController(text: row?.party?.draft.name),
        phone = TextEditingController(text: row?.party?.draft.phone),
        whatsapp = TextEditingController(text: row?.party?.draft.whatsapp),
        email = TextEditingController(text: row?.party?.draft.email),
        address = TextEditingController(text: row?.party?.draft.address),
        code = TextEditingController(text: row?.draft.code),
        company = TextEditingController(text: row?.draft.company),
        terms = TextEditingController(
          text: row == null
              ? (kind == PartyKind.supplier ? '0' : '')
              : row.draft.terms?.toString(),
        ),
        credit = TextEditingController(
          text: row?.draft.creditLimit?.toPlainString(),
        ),
        currency = row?.currency ?? _unknown(
          row?.draft.defaultCurrencyId ?? row?.draft.creditLimit?.currencyId,
        ),
        priceList = kind == PartyKind.customer
            ? row?.priceList ?? _unknown(row?.draft.defaultPriceListId) : null;

  PartyType type;
  final TextEditingController name, phone, whatsapp, email, address;
  final TextEditingController code, company, terms, credit;
  PartyReference? currency;
  PartyReference? priceList;

  static PartyReference? _unknown(int? id) =>
      id == null ? null : PartyReference(id: id, label: '');

  PartyDraft get identity => PartyDraft(
    type: type, name: name.text, phone: phone.text,
    whatsapp: whatsapp.text, email: email.text, address: address.text,
  );

  PartyRoleDraft? role(PartyKind kind) {
    if (kind == PartyKind.supplier) {
      final value = terms.text.trim();
      final days = int.tryParse(value);
      if (value.isNotEmpty && days == null) return null;
      return PartyRoleDraft(
        kind: kind, code: code.text, company: company.text, terms: days,
        defaultCurrencyId: currency?.id,
      );
    }
    final amount = credit.text.trim();
    Money? limit;
    if (amount.isNotEmpty) {
      final id = currency?.id;
      if (id == null || !RegExp(r'^\d+(\.\d{1,4})?$').hasMatch(amount)) {
        return null;
      }
      try {
        limit = Money.parse(amount, id);
      } on FormatException {
        return null;
      }
    }
    return PartyRoleDraft(
      kind: kind, code: code.text, creditLimit: limit,
      defaultPriceListId: priceList?.id,
    );
  }

  List<TextEditingController> get controllers => [
    name, phone, whatsapp, email, address, code, company, terms, credit,
  ];

  Object get snapshot => (
    type, name.text.trim(), phone.text.trim(), whatsapp.text.trim(),
    email.text.trim(), address.text.trim(), code.text.trim(), company.text.trim(),
    terms.text.trim(), credit.text.trim(), currency?.id, priceList?.id,
  );

  void dispose() {
    for (final controller in [
      name, phone, whatsapp, email, address, code, company, terms, credit,
    ]) {
      controller.dispose();
    }
  }
}
