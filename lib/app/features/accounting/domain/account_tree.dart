import 'accounting_models.dart';

enum AccountOrder { code, name }

enum AccountProblem {
  invalid,
  invalidParent,
  children,
  systemFields,
  movement,
  activeChildren,
  mapped,
  unknownMovement,
}

class AccountTree {
  AccountTree(this.accounts)
    : byId = {for (final row in accounts) row.id: row} {
    for (final row in accounts) {
      _children.putIfAbsent(row.parentId, () => []).add(row);
    }
  }

  final List<GlAccount> accounts;
  final Map<int, GlAccount> byId;
  final _children = <int?, List<GlAccount>>{};

  List<GlAccount> children(int? id, {AccountOrder order = AccountOrder.code}) =>
      _sorted(_children[id] ?? const <GlAccount>[], order);

  List<GlAccount> roots(AccountOrder order) {
    return _sorted(
      accounts.where((row) {
        if (row.parentId == null || !byId.containsKey(row.parentId)) {
          return true;
        }
        // A corrupt cycle is represented once, at its lowest ID.
        final seen = <int>{};
        GlAccount? current = row;
        while (current != null) {
          if (!seen.add(current.id)) {
            final cycle = <int>{current.id};
            var next = byId[current.parentId];
            while (next != null && cycle.add(next.id)) {
              next = byId[next.parentId];
            }
            return cycle.contains(row.id) &&
                cycle.every((id) => row.id <= id);
          }
          current = byId[current.parentId];
        }
        return false;
      }),
      order,
    );
  }

  /// Build only rows reachable through expanded nodes, avoiding recursive
  /// widget construction and ensuring corrupt cycles cannot loop.
  Iterable<(GlAccount, int)> visibleRows(
    List<GlAccount> roots,
    AccountOrder order,
    Set<int> expanded, {
    bool flat = false,
  }) sync* {
    final seen = <int>{};
    final stack = <(GlAccount, int)>[
      for (final root in roots.reversed) (root, 0),
    ];
    while (stack.isNotEmpty) {
      final (row, depth) = stack.removeLast();
      if (!seen.add(row.id)) continue;
      yield (row, depth);
      if (!flat && expanded.contains(row.id)) {
        for (final child in children(row.id, order: order).reversed) {
          stack.add((child, depth + 1));
        }
      }
    }
  }

  Set<int> descendants(int id) {
    final visited = <int>{id};
    final pending = <int>[id];
    while (pending.isNotEmpty) {
      for (final child in children(pending.removeLast())) {
        if (visited.add(child.id)) pending.add(child.id);
      }
    }
    return visited..remove(id);
  }

  List<GlAccount> parentOptions(int? id) {
    final excluded = id == null ? <int>{} : {id, ...descendants(id)};
    return _sorted(
      accounts.where(
        (row) => row.active && !row.postable && !excluded.contains(row.id),
      ),
      AccountOrder.code,
    );
  }

  List<String> parentPath(GlAccount row) {
    final path = <String>[];
    final seen = <int>{row.id};
    var parent = byId[row.parentId];
    while (parent != null && seen.add(parent.id)) {
      path.add(parent.name);
      parent = byId[parent.parentId];
    }
    return path.reversed.toList();
  }

  List<GlAccount> filtered({
    String search = '',
    AccountType? type,
    bool? active,
    AccountOrder order = AccountOrder.code,
  }) {
    final term = search.trim().toLowerCase();
    return _sorted(
      accounts.where(
        (row) =>
            (type == null || row.type == type) &&
            (active == null || row.active == active) &&
            (row.code.toLowerCase().contains(term) ||
                row.name.toLowerCase().contains(term)),
      ),
      order,
    );
  }

  AccountProblem? validate(
    AccountDraft draft,
    GlAccount? original,
    AccountingSnapshot snapshot, {
    required bool completeMovementScope,
  }) {
    if (!draft.valid) return AccountProblem.invalid;
    if (original != null && original.system &&
        (draft.parentId != original.parentId ||
            draft.code.trim() != original.code ||
            draft.type != original.type ||
            draft.normalBalance != original.normalBalance)) {
      return AccountProblem.systemFields;
    }
    if (draft.parentId != null &&
        draft.parentId != original?.parentId) {
      final parent = byId[draft.parentId];
      if (!parentOptions(original?.id).contains(parent) ||
          parent?.type != draft.type) {
        return AccountProblem.invalidParent;
      }
    } else if (draft.parentId != null &&
        byId[draft.parentId]?.type != draft.type) {
      return AccountProblem.invalidParent;
    }
    if (original != null) {
      if (children(original.id).any((child) => child.type != draft.type)) {
        return AccountProblem.invalidParent;
      }
      if (!draft.postable && original.postable &&
          snapshot.mappings.any((row) => row.accountId == original.id)) {
        return AccountProblem.mapped;
      }
      if (draft.postable && children(original.id).isNotEmpty) {
        return AccountProblem.children;
      }
      if (!draft.active && original.active) {
        return deactivateProblem(
          original,
          snapshot,
          completeMovementScope: completeMovementScope,
        );
      }
    }
    return null;
  }

  AccountProblem? deactivateProblem(
    GlAccount row,
    AccountingSnapshot snapshot, {
    required bool completeMovementScope,
  }) {
    if (children(row.id).any((child) => child.active)) {
      return AccountProblem.activeChildren;
    }
    if (snapshot.mappings.any((mapping) => mapping.accountId == row.id)) {
      return AccountProblem.mapped;
    }
    final balance = snapshot.balances[row.id];
    if (balance?.hasMovement == true) return AccountProblem.movement;
    if (!completeMovementScope || balance == null) {
      return AccountProblem.unknownMovement;
    }
    return null;
  }

  List<GlAccount> _sorted(Iterable<GlAccount> rows, AccountOrder order) =>
      rows.toList()..sort((a, b) {
        final first = order == AccountOrder.code
            ? a.code.compareTo(b.code)
            : a.name.compareTo(b.name);
        return first == 0 ? a.id.compareTo(b.id) : first;
      });
}
