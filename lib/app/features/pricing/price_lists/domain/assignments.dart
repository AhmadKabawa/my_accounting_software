import 'package:accounting_software/app/core/error/failures/failure.dart';

typedef ListLinks = Map<int, bool>;
typedef PriceChoices = Map<int, String>;

abstract interface class AssignmentRepository {
  Future<PriceChoices> choices({int? terminalBranch});
  Future<ListLinks> read(Object target);
  Future<void> insert(Object target, int id);
  Future<void> toggle(Object target, int id, bool primary);
  Future<void> remove(Object target, int id);
}

class SaveAssignments {
  SaveAssignments(this.repo, this.allowed);
  final AssignmentRepository repo;
  final bool Function() allowed;
  bool _busy = false;
  void check() {
    if (!allowed()) throw const PermissionFailure();
  }

  static bool matches(ListLinks links, Set<int> selected, int? primary) =>
      links.length == selected.length &&
      selected.every((id) => links[id] == (id == primary));
  Future<({ListLinks actual, bool complete})?> call(
    Object target,
    ListLinks original,
    Set<int> ids,
    int? primary,
  ) async {
    if (_busy) return null;
    check();
    if (ids.isEmpty ? primary != null : !ids.contains(primary))
      throw const ValidationFailure();
    _busy = true;
    try {
      final current = await repo.read(target);
      check();
      if (current.length != original.length ||
          original.keys.any((id) => current[id] != original[id]))
        return (actual: current, complete: false);
      try {
        for (final id in ids.difference(current.keys.toSet())) {
          check();
          await repo.insert(target, id);
        }
        for (final old in current.keys.where(
          (id) => current[id]! && id != primary,
        )) {
          check();
          await repo.toggle(target, old, false);
        }
        if (primary != null && current[primary] != true) {
          check();
          await repo.toggle(target, primary, true);
        }
        for (final id in current.keys.toSet().difference(ids)) {
          check();
          await repo.remove(target, id);
        }
      } catch (_) {
        // Partial writes and lost responses both require an authoritative read.
      }
      check();
      final actual = await repo.read(target);
      check();
      return (actual: actual, complete: matches(actual, ids, primary));
    } finally {
      _busy = false;
    }
  }
}
