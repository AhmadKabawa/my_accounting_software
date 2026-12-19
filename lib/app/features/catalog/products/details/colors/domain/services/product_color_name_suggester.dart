class ProductColorNameSuggester {
  const ProductColorNameSuggester();

  String? suggest({
    required String currentName,
    required String? previousSuggestion,
    required Iterable<String> referenceNames,
  }) {
    final names = referenceNames
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty)
        .toSet();
    if (names.isEmpty) return null;
    if (currentName.trim().isNotEmpty && currentName != previousSuggestion) {
      return null;
    }
    return names.join(' + ');
  }
}
