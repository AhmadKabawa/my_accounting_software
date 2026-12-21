import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/parties/data/party_mapping.dart';
import 'package:accounting_software/app/features/parties/data/party_queries.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/domain/party_children.dart';

void main() {
  test('balance filter combines with active, search and page size; clear resets it', () {
    final query = const PartyQuery(search: 'co', active: true, pageSize: 50)
        .copyWith(balanceFilter: PartyBalanceFilter.owes, page: 1);
    expect(query.copyWith(balanceFilter: PartyBalanceFilter.owed).active, isTrue);
    expect(query.copyWith(balanceFilter: PartyBalanceFilter.owed).search, 'co');
    expect(query.cleared().balanceFilter, PartyBalanceFilter.all);
    expect(query.cleared().pageSize, 50);
    expect(PartyQueries.roles(PartyKind.customer, query, partyId: 5)['party_id'], 'eq.5');
  });

  test('party must have bounded nonempty name', () {
    expect(const PartyDraft(type: PartyType.person, name: ' ').isValid,
        isFalse);
    expect(const PartyDraft(type: PartyType.company, name: 'Supply').isValid,
        isTrue);
  });
  test('terms are nonnegative int and customer limit is exact', () {
    expect(const PartyRoleDraft(kind: PartyKind.supplier, terms: -1).isValid,
        isFalse);
    for (final value in ['-0.01', '0.00001', '10000000000000000']) {
      expect(PartyRoleDraft(kind: PartyKind.customer,
        creditLimit: Money.parse(value, 1)).isValid, isFalse);
    }
    final draft = PartyRoleDraft(kind: PartyKind.customer,
      creditLimit: Money.parse('1234567890123456.1234', 3));
    expect(draft.isValid, isTrue);
    expect(PartyMapping.roleBody(draft)['credit_limit'],
        '1234567890123456.1234');
    expect(PartyMapping.roleBody(draft)['credit_limit_currency_id'], 3);
  });
  test('supplier role never writes customer columns or state', () {
    final body = PartyMapping.roleBody(const PartyRoleDraft(
      kind: PartyKind.supplier, terms: 15, defaultCurrencyId: 3,
    ));
    expect(body['payment_terms_days'], 15);
    expect(body.containsKey('credit_limit'), isFalse);
    expect(body.containsKey('is_active'), isFalse);
  });
  test('conversion cannot write without an existing or new party', () {
    const role = PartyRoleDraft(kind: PartyKind.supplier);
    expect(const PartySaveRequest(role: role).isValid, isFalse);
    expect(const PartySaveRequest(role: role, partyId: 2).isValid, isTrue);
    expect(const PartySaveRequest(role: role, roleId: 1).isValid, isFalse);
  });
  test('server search escapes wildcard and scopes role and note reference', () {
    final supplier = PartyQueries.roles(PartyKind.supplier,
        const PartyQuery(search: '%_', active: true));
    expect(supplier['select'], contains('party_match:parties()'));
    expect(supplier['or'], contains('company_name.ilike'));
    expect(supplier['party_match.or'], contains(r'\%'));
    expect(supplier['is_active'], 'eq.true');
    final customer = PartyQueries.roles(PartyKind.customer,
        const PartyQuery(search: '123'));
    expect(customer['or'], isNot(contains('company_name')));
    expect(PartyQueries.references(
      PartyReferenceKind.invoice, '', supplierId: 3,
    )['supplier_id'], 'eq.3');
    expect(() => PartyQueries.references(PartyReferenceKind.invoice, ''),
        throwsArgumentError);
  });
  test('status and resolution timestamp always change together', () {
    final date = DateTime.utc(2026, 12, 19);
    final closed = PartyMapping.noteStatusBody(
      SupplierNoteStatus.resolved, date,
    );
    expect(closed['status'], 'RESOLVED');
    expect(closed['resolved_at'], date.toIso8601String());
    final reopened = PartyMapping.noteStatusBody(
      SupplierNoteStatus.open, date,
    );
    expect(reopened['status'], 'OPEN');
    expect(reopened['resolved_at'], isNull);
  });
  test('address requires real address', () {
    expect(const CustomerAddressDraft(address: ' ').isValid, isFalse);
    expect(const CustomerAddressDraft(address: 'X', isDefault: true).isValid,
        isTrue);
  });
  test('RLS hidden party is not replaced with fake name', () {
    final result = PartyMapping.role(PartyKind.supplier, {
      'id': 8, 'party_id': 2, 'is_active': true, 'party': null,
    });
    expect(result.party, isNull);
    expect(result.partyId, 2);
  });
}
