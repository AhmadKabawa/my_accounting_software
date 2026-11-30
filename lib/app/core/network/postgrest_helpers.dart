/// Small helpers shared by every PostgREST data source.
abstract final class PostgrestValue {
  /// Escapes a value for a quoted PostgREST string literal.
  ///
  /// Use [escapeLike] for user input in an `ilike` pattern; this method only
  /// escapes the PostgREST string quoting layer.
  static String escapeFilter(String value) =>
      value.replaceAll(r'\', r'\\').replaceAll('"', r'\"');

  /// Escapes user input for a PostgREST `ilike` pattern.
  ///
  /// First escape LIKE metacharacters (backslash, percent and underscore),
  /// then escape the resulting string for PostgREST's quoted filter syntax.
  /// User-supplied `*` is removed because PostgREST uses it as a wildcard.
  static String escapeLike(String value) {
    final likeValue = value
        .replaceAll('*', '')
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
    return escapeFilter(likeValue);
  }

  /// The trimmed text, or null when it is blank (empty columns are stored as
  /// NULL, not as an empty string).
  static String? nullableTrim(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  /// The only row of a `Prefer: return=representation` response.
  static T single<T>(
    List<dynamic> rows,
    T Function(Map<String, dynamic> json) fromJson, {
    required String what,
  }) {
    if (rows.length != 1 || rows.single is! Map<String, dynamic>) {
      throw FormatException('Expected one $what from PostgREST');
    }
    return fromJson(rows.single as Map<String, dynamic>);
  }
}
