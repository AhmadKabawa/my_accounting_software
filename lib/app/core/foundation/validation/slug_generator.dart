import 'dart:math';

/// Produces stable-format ASCII slugs, including transliteration of Arabic
/// names. This helper is pure Dart and has no external dependencies.
abstract final class SlugGenerator {
  static final RegExp _unsupported = RegExp(r'[^a-z0-9]+');
  static final RegExp _edgeHyphens = RegExp(r'^-+|-+$');
  static final RegExp _arabicMarks = RegExp(r'[\u064B-\u065F\u0670]');

  static const Map<String, String> _transliteration = {
    'ا': 'a',
    'أ': 'a',
    'إ': 'i',
    'آ': 'a',
    'ب': 'b',
    'ت': 't',
    'ث': 'th',
    'ج': 'j',
    'ح': 'h',
    'خ': 'kh',
    'د': 'd',
    'ذ': 'dh',
    'ر': 'r',
    'ز': 'z',
    'س': 's',
    'ش': 'sh',
    'ص': 's',
    'ض': 'd',
    'ط': 't',
    'ظ': 'z',
    'ع': 'a',
    'غ': 'gh',
    'ف': 'f',
    'ق': 'q',
    'ك': 'k',
    'ل': 'l',
    'م': 'm',
    'ن': 'n',
    'ه': 'h',
    'ة': 'h',
    'و': 'w',
    'ؤ': 'w',
    'ي': 'y',
    'ئ': 'y',
    'ى': 'a',
    'ء': '',
    '٠': '0',
    '١': '1',
    '٢': '2',
    '٣': '3',
    '٤': '4',
    '٥': '5',
    '٦': '6',
    '٧': '7',
    '٨': '8',
    '٩': '9',
    '۰': '0',
    '۱': '1',
    '۲': '2',
    '۳': '3',
    '۴': '4',
    '۵': '5',
    '۶': '6',
    '۷': '7',
    '۸': '8',
    '۹': '9',
  };

  /// Returns a slug matching `^[a-z0-9]+(-[a-z0-9]+)*$`.
  ///
  /// [fallbackSuffix] is injectable for deterministic tests. Production uses
  /// a short cryptographically secure random suffix only when transliteration
  /// leaves no usable characters.
  static String generate(String value, {String Function()? fallbackSuffix}) {
    final normalized = value.trim().replaceAll(_arabicMarks, '').toLowerCase();
    final buffer = StringBuffer();
    for (final rune in normalized.runes) {
      final character = String.fromCharCode(rune);
      buffer.write(_transliteration[character] ?? character);
    }
    final slug = buffer
        .toString()
        .replaceAll(_unsupported, '-')
        .replaceAll(_edgeHyphens, '');
    if (slug.isNotEmpty) return slug;

    final suffix = (fallbackSuffix ?? _randomSuffix)();
    final safeSuffix = suffix.toLowerCase().replaceAll(_unsupported, '');
    return 'item-${safeSuffix.isEmpty ? _randomSuffix() : safeSuffix}';
  }

  static String _randomSuffix() =>
      Random.secure().nextInt(0x1000000).toRadixString(16).padLeft(6, '0');
}
