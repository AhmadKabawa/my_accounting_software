import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';

enum _Field { name, code, status }

void main() {
  test('criteria are immutable and adding/removing preserves order', () {
    final source = [
      const SortCriterion(_Field.name, SortDirection.descending),
      const SortCriterion(_Field.code, SortDirection.ascending),
    ];
    final criteria = SortCriteria<_Field>.of(source);
    source.clear();

    expect(criteria.criteria.map((item) => item.field), [
      _Field.name,
      _Field.code,
    ]);
    expect(
      () => criteria.criteria.add(
        const SortCriterion(_Field.status, SortDirection.ascending),
      ),
      throwsUnsupportedError,
    );
    expect(criteria.removeAt(0).criteria.single.field, _Field.code);
    expect(criteria.removeAt(1).length, 1);
  });

  test('field replacement retains direction and rejects duplicate fields', () {
    const criteria = SortCriteria<_Field>.single(
      _Field.name,
      direction: SortDirection.descending,
    );

    final replacement = criteria.add(
      const SortCriterion(_Field.code, SortDirection.ascending),
    );

    expect(
      replacement.replaceField(0, _Field.status).criteria.first,
      const SortCriterion(_Field.status, SortDirection.descending),
    );
    expect(replacement.replaceField(0, _Field.code), same(replacement));
  });

  test('move operations and table promotion keep secondary criteria', () {
    final criteria = SortCriteria<_Field>.of([
      const SortCriterion(_Field.name, SortDirection.ascending),
      const SortCriterion(_Field.code, SortDirection.descending),
      const SortCriterion(_Field.status, SortDirection.ascending),
    ]);

    expect(criteria.moveDown(0).criteria[1].field, _Field.name);
    expect(criteria.moveUp(2).criteria[1].field, _Field.status);
    final promoted = criteria.promote(_Field.code, SortDirection.ascending);
    expect(promoted.criteria.map((item) => item.field), [
      _Field.code,
      _Field.name,
      _Field.status,
    ]);
    expect(promoted.criteria.first.direction, SortDirection.ascending);
  });

  test('promoting a new field respects the configured maximum', () {
    const criteria = SortCriteria<_Field>.single(_Field.name);

    expect(
      criteria.promote(_Field.code, SortDirection.descending, maxSorts: 1),
      same(criteria),
    );
  });
}
