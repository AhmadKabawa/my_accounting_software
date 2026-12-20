/// Lexical guard applied before jsonDecode on untrusted import text.
abstract final class PrintTemplateJsonGuard {
  static bool exceedsPreflightBounds(
    String source, {
    required int maxDepth,
    required int maxValues,
  }) {
    var depth = 0;
    var values = 0;
    var inString = false;
    var escaped = false;
    var inPrimitive = false;

    for (final codeUnit in source.codeUnits) {
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (codeUnit == 92) {
          escaped = true;
        } else if (codeUnit == 34) {
          inString = false;
          inPrimitive = false;
        }
        continue;
      }

      if (codeUnit == 34) {
        inString = true;
        inPrimitive = false;
        values++;
      } else if (codeUnit == 123 || codeUnit == 91) {
        depth++;
        values++;
        inPrimitive = false;
      } else if (codeUnit == 125 || codeUnit == 93) {
        depth--;
        inPrimitive = false;
      } else if (codeUnit == 44 || codeUnit == 58) {
        inPrimitive = false;
      } else if (codeUnit == 32 ||
          codeUnit == 9 ||
          codeUnit == 10 ||
          codeUnit == 13) {
        continue;
      } else if (!inPrimitive) {
        values++;
        inPrimitive = true;
      }

      if (depth > maxDepth || values > maxValues) return true;
    }
    return false;
  }

  static bool containsUnsafeString(Object? value) {
    const scheme =
        r'\b[a-z][a-z0-9+.-]*://|\b(?:javascript|data|file|mailto|tel|blob|intent):';
    final unsafe = RegExp(
      r'<\s*/?\s*(?:script|html|iframe|object|embed)\b|</?[a-z][^>]*>|' +
          scheme,
      caseSensitive: false,
    );
    if (value is String) return unsafe.hasMatch(value);
    if (value is Map) {
      return value.entries.any(
        (entry) =>
            containsUnsafeString(entry.key) ||
            containsUnsafeString(entry.value),
      );
    }
    if (value is List) return value.any(containsUnsafeString);
    return false;
  }
}
