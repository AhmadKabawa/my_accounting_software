import 'package:equatable/equatable.dart';

enum SortDirection { ascending, descending }

class SortCriterion<F extends Object> extends Equatable {
  const SortCriterion(this.field, this.direction);

  final F field;
  final SortDirection direction;

  bool get ascending => direction == SortDirection.ascending;

  SortCriterion<F> withDirection(SortDirection value) =>
      value == direction ? this : SortCriterion(field, value);

  SortCriterion<F> withField(F value) =>
      value == field ? this : SortCriterion(value, direction);

  @override
  List<Object?> get props => [field, direction];
}

/// Immutable, ordered sort criteria for domain list queries.
class SortCriteria<F extends Object> extends Equatable {
  const SortCriteria.single(
    F field, {
    SortDirection direction = SortDirection.ascending,
  }) : _hasFirst = true,
       _firstField = field,
       _firstDirection = direction,
       _rest = const [];

  const SortCriteria.empty()
    : _hasFirst = false,
      _firstField = null,
      _firstDirection = SortDirection.ascending,
      _rest = const [];

  factory SortCriteria.of(Iterable<SortCriterion<F>> criteria) {
    final values = criteria.toList(growable: false);
    final fields = values.map((criterion) => criterion.field).toSet();
    if (fields.length != values.length) {
      throw ArgumentError.value(criteria, 'criteria', 'Fields must be unique');
    }
    return SortCriteria._(
      hasFirst: values.isNotEmpty,
      firstField: values.isEmpty ? null : values.first.field,
      firstDirection: values.isEmpty
          ? SortDirection.ascending
          : values.first.direction,
      rest: values.length < 2 ? const [] : List.unmodifiable(values.skip(1)),
    );
  }

  const SortCriteria._({
    required bool hasFirst,
    required F? firstField,
    required SortDirection firstDirection,
    required List<SortCriterion<F>> rest,
  }) : _hasFirst = hasFirst,
       _firstField = firstField,
       _firstDirection = firstDirection,
       _rest = rest;

  final bool _hasFirst;
  final F? _firstField;
  final SortDirection _firstDirection;
  final List<SortCriterion<F>> _rest;

  List<SortCriterion<F>> get criteria {
    final firstField = _firstField;
    return List.unmodifiable([
      if (_hasFirst && firstField != null)
        SortCriterion<F>(firstField, _firstDirection),
      ..._rest,
    ]);
  }

  bool get isEmpty => !_hasFirst;
  int get length => (_hasFirst ? 1 : 0) + _rest.length;

  SortCriteria<F> add(SortCriterion<F> criterion, {int maxSorts = 0}) {
    if (criteria.any((item) => item.field == criterion.field) ||
        (maxSorts > 0 && length >= maxSorts)) {
      return this;
    }
    return SortCriteria.of([...criteria, criterion]);
  }

  SortCriteria<F> removeAt(int index) {
    final current = criteria.toList();
    if (current.length <= 1 || index < 0 || index >= current.length) {
      return this;
    }
    return SortCriteria.of(current..removeAt(index));
  }

  SortCriteria<F> replaceField(int index, F field) {
    final current = criteria.toList();
    if (index < 0 ||
        index >= current.length ||
        current.asMap().entries.any(
          (entry) => entry.key != index && entry.value.field == field,
        )) {
      return this;
    }
    current[index] = current[index].withField(field);
    return SortCriteria.of(current);
  }

  SortCriteria<F> withDirection(int index, SortDirection direction) {
    final current = criteria.toList();
    if (index < 0 || index >= current.length) return this;
    current[index] = current[index].withDirection(direction);
    return SortCriteria.of(current);
  }

  SortCriteria<F> moveUp(int index) => _move(index, index - 1);

  SortCriteria<F> moveDown(int index) => _move(index, index + 1);

  SortCriteria<F> promote(
    F field,
    SortDirection direction, {
    int maxSorts = 0,
  }) {
    final current = criteria.toList();
    final index = current.indexWhere((criterion) => criterion.field == field);
    if (index >= 0) {
      final promoted = current.removeAt(index).withDirection(direction);
      return SortCriteria.of([promoted, ...current]);
    }
    if (maxSorts > 0 && current.length >= maxSorts) return this;
    return SortCriteria.of([SortCriterion(field, direction), ...current]);
  }

  SortCriteria<F> _move(int from, int to) {
    final current = criteria.toList();
    if (from < 0 || from >= current.length || to < 0 || to >= current.length) {
      return this;
    }
    final moved = current.removeAt(from);
    current.insert(to, moved);
    return SortCriteria.of(current);
  }

  @override
  List<Object?> get props => [criteria];
}
