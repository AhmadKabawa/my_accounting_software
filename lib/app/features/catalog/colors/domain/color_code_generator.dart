import 'package:accounting_software/app/features/catalog/colors/domain/color_hue.dart';

/// Builds a stable, searchable color code from the canonical HEX value.
///
/// The family prefix makes codes easy to scan and group; the complete
/// normalized HEX suffix keeps different colors distinct. Opaque RGBA and RGB
/// representations share one code. A missing HEX has no client-side code:
/// the backend must assign its stable ID-based fallback.
String? generateColorCode(String? hex) {
  final normalized = normalizeColorHex(hex);
  if (normalized == null) return null;

  final family = classifyFamily(normalized);
  final prefix = _familyPrefixes[family] ?? 'CLR';
  return '$prefix-$normalized';
}

/// Canonicalizes shorthand, casing and fully opaque alpha.
String? normalizeColorHex(String? hex) {
  if (hex == null) return null;
  final value = hex.trim().replaceFirst(RegExp(r'^#'), '').toUpperCase();
  if (RegExp(r'^[0-9A-F]{3}$').hasMatch(value)) {
    return value.split('').map((channel) => '$channel$channel').join();
  }
  if (RegExp(r'^[0-9A-F]{6}$').hasMatch(value)) return value;
  if (RegExp(r'^[0-9A-F]{8}$').hasMatch(value)) {
    return value.endsWith('FF') ? value.substring(0, 6) : value;
  }
  return null;
}

const _familyPrefixes = <ColorFamily, String>{
  ColorFamily.red: 'RED',
  ColorFamily.orange: 'ORG',
  ColorFamily.yellow: 'YEL',
  ColorFamily.green: 'GRN',
  ColorFamily.turquoise: 'TRQ',
  ColorFamily.cyan: 'CYN',
  ColorFamily.blue: 'BLU',
  ColorFamily.violet: 'VIO',
  ColorFamily.pinkPurple: 'PNK',
  ColorFamily.brown: 'BRN',
  ColorFamily.white: 'WHT',
  ColorFamily.gray: 'GRY',
  ColorFamily.black: 'BLK',
  ColorFamily.unspecified: 'CLR',
};
