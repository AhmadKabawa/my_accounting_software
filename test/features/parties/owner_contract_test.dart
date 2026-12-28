import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/parties/owners/data/owner_repository_impl.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner.dart';

void main() {
  test('optional exact ownership percentage is limited by range and scale', () {
    for (final good in [null, '0', '100', '12.3456']) {
      expect(OwnerDraft.validPercentage(good == null ? null : Decimal.parse(good)), isTrue);
    }
    for (final bad in ['-0.0001', '100.0001', '1.23456']) {
      expect(OwnerDraft.validPercentage(Decimal.parse(bad)), isFalse);
    }
  });

  test('owner search and relationship sorting take place before pagination', () {
    final parameters = OwnerRepositoryImpl.listParameters(const OwnerQuery(search: 'A', active: true));
    expect(parameters['order'], 'party(name).asc.nullslast,id.asc');
    expect(parameters['party_match.or'], '(name.ilike."*A*",phone.ilike."*A*")');
    expect(parameters['party_match'], 'not.is.null');
    expect(parameters['is_active'], 'eq.true');
    expect(OwnerRepositoryImpl.listParameters(const OwnerQuery(sort: OwnerSort.percentage, ascending: false))['order'],
      'ownership_percentage.desc.nullslast,id.asc');
  });

  test('missing party relation and percentage remain unknown; edit cannot send party ID', () {
    final owner = OwnerRepositoryImpl.decode({
      'id': 8, 'party_id': 9, 'ownership_percentage': null,
      'is_active': true, 'updated_at': '2026-12-28T15:00:00.123456Z',
    });
    expect(owner.party, isNull);
    expect(owner.draft.percentage, isNull);
    expect(OwnerRepositoryImpl.body(owner.draft, create: false), isNot(contains('party_id')));
    expect(OwnerRepositoryImpl.body(OwnerDraft(partyId: 9, percentage: Decimal.parse('12.3456')), create: true)['ownership_percentage'], '12.3456');
  });
}
