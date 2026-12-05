/// Shared name normalization for catalog lookup and duplicate detection.
abstract final class CatalogNameNormalizer {
  static final RegExp _spaces = RegExp(r'\\s+');
  static final RegExp _alef = RegExp('[أإآٱ]');

  static String normalize(String value) => value
      .trim()
      .toLowerCase()
      .replaceAll('ـ', '')
      .replaceAll(_alef, 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll(_spaces, ' ');
}
