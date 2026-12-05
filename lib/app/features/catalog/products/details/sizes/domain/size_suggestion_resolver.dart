class SizeGroupSuggestionLink {
  const SizeGroupSuggestionLink({
    required this.sizeGroupId,
    required this.genderId,
    required this.sortOrder,
  });
  final int sizeGroupId;
  final int? genderId;
  final int sortOrder;
}

class SizeGroupSuggestionResolver {
  const SizeGroupSuggestionResolver();

  List<int> resolve({
    required Iterable<int> selectedGenderIds,
    required Iterable<SizeGroupSuggestionLink> links,
    Map<int, String> groupNames = const {},
  }) {
    final rows = links.toList();
    final genders = selectedGenderIds.toSet().toList()..sort();
    final selected = <int>{};
    if (genders.isEmpty) {
      selected.addAll(
        rows.where((row) => row.genderId == null).map((row) => row.sizeGroupId),
      );
    } else {
      for (final genderId in genders) {
        final exact = rows.where((row) => row.genderId == genderId).toList();
        final candidates = exact.isNotEmpty
            ? exact
            : rows.where((row) => row.genderId == null);
        selected.addAll(candidates.map((row) => row.sizeGroupId));
      }
    }
    final order = <int, int>{};
    for (final row in rows) {
      if (selected.contains(row.sizeGroupId)) {
        final previous = order[row.sizeGroupId];
        if (previous == null || row.sortOrder < previous)
          order[row.sizeGroupId] = row.sortOrder;
      }
    }
    return selected.toList()..sort((a, b) {
      final byOrder = (order[a] ?? 0).compareTo(order[b] ?? 0);
      if (byOrder != 0) return byOrder;
      final byName = (groupNames[a] ?? '')
          .toLowerCase()
          .compareTo((groupNames[b] ?? '').toLowerCase());
      return byName == 0 ? a.compareTo(b) : byName;
    });
  }
}
