/// Product and item IDs come from the same authorized document. Legacy lines
/// retain their item identity even when their display labels match.
Iterable<List<T>> groupSalesLines<T>(
  Iterable<T> lines, {
  required (int?, int) Function(T line) identity,
}) {
  final groups = <(int?, int?), List<T>>{};
  for (final line in lines) {
    final (productId, itemId) = identity(line);
    final key = (productId, productId == null ? itemId : null);
    groups.putIfAbsent(key, () => []).add(line);
  }
  return groups.values;
}
