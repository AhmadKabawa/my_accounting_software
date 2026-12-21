import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';

class CustomerAddressDraft extends Equatable {
  const CustomerAddressDraft({
    required this.address,
    this.label,
    this.city,
    this.phone,
    this.isDefault = false,
  });
  final String address;
  final String? label;
  final String? city;
  final String? phone;
  final bool isDefault;
  bool get isValid =>
      address.trim().isNotEmpty && address.trim().length <= 1000 &&
      validPartyText(label, 50) &&
      validPartyText(city, 100) &&
      validPartyText(phone, 50);
  @override
  List<Object?> get props => [address, label, city, phone, isDefault];
}

class CustomerAddress extends Equatable {
  const CustomerAddress({
    required this.id,
    required this.customerId,
    required this.draft,
  });
  final int id;
  final int customerId;
  final CustomerAddressDraft draft;
  @override
  List<Object?> get props => [id, customerId, draft];
}

enum SupplierNoteType {
  missingItem('MISSING_ITEM'),
  wrongColor('WRONG_COLOR'),
  invoiceIssue('INVOICE_ISSUE');

  const SupplierNoteType(this.code);
  final String code;
  static SupplierNoteType parse(String code) =>
      values.firstWhere((value) => value.code == code);
}

enum SupplierNoteStatus {
  open('OPEN'),
  resolved('RESOLVED');

  const SupplierNoteStatus(this.code);
  final String code;
  static SupplierNoteStatus parse(String code) =>
      values.firstWhere((value) => value.code == code);
}

class SupplierNoteDraft extends Equatable {
  const SupplierNoteDraft({
    required this.type,
    required this.note,
    this.invoiceId,
  });
  final SupplierNoteType type;
  final String note;
  final int? invoiceId;
  bool get isValid => note.trim().isNotEmpty &&
      (invoiceId == null || invoiceId! > 0);
  @override
  List<Object?> get props => [type, note, invoiceId];
}

class SupplierNote extends Equatable {
  const SupplierNote({
    required this.id,
    required this.supplierId,
    required this.draft,
    required this.status,
    required this.createdAt,
    this.resolvedAt,
    this.invoice,
  });
  final int id;
  final int supplierId;
  final SupplierNoteDraft draft;
  final SupplierNoteStatus status;
  final DateTime createdAt;
  final DateTime? resolvedAt;
  final PartyReference? invoice;
  @override
  List<Object?> get props => [
    id, supplierId, draft, status, createdAt, resolvedAt, invoice,
  ];
}

/// Values from the security-invoker view, never aggregate local pages.
/// The signed balance convention remains open in B-75.
class PartyBalance extends Equatable {
  const PartyBalance({
    required this.partyId,
    required this.currencyCode,
    required this.balance,
    required this.debit,
    required this.credit,
  });
  final int partyId;
  final String currencyCode;
  final Money balance;
  final Money debit;
  final Money credit;
  @override
  List<Object?> get props => [partyId, currencyCode, balance, debit, credit];
}
