import 'dart:math' as math;

/// HSL parsing and color-family classification for HEX values.
class ColorHsl {
  const ColorHsl(this.hue, this.saturation, this.lightness);
  final double hue, saturation, lightness;
}

ColorHsl? hexToHsl(String? hex) {
  final normalized = _normalizeHex(hex);
  if (normalized == null) return null;
  final value = normalized.length == 6
      ? normalized
      : normalized.substring(0, 6);
  final r = int.parse(value.substring(0, 2), radix: 16) / 255,
      g = int.parse(value.substring(2, 4), radix: 16) / 255,
      b = int.parse(value.substring(4, 6), radix: 16) / 255;
  final max = math.max(r, math.max(g, b)),
      min = math.min(r, math.min(g, b)),
      delta = max - min,
      l = (max + min) / 2;
  double h = 0, s = 0;
  if (delta != 0) {
    s = delta / (1 - (2 * l - 1).abs());
    if (max == r) h = 60 * (((g - b) / delta) % 6);
    if (max == g) h = 60 * ((b - r) / delta + 2);
    if (max == b) h = 60 * ((r - g) / delta + 4);
  }
  if (h < 0) h += 360;
  return ColorHsl(h, s, l);
}


/// WCAG relative luminance of an RGB HEX color, in the range 0..1.
///
/// This is the lightness tie-breaker for colors within one family. It is a
/// pure reference calculation only; paginated catalog results must be sorted
/// by the backend, never by applying this value to the current page.
double? relativeLuminance(String? hex) {
  final normalized = _normalizeHex(hex);
  if (normalized == null) return null;

  final value = normalized.substring(0, 6);
  double linearChannel(String channel) {
    final srgb = int.parse(channel, radix: 16) / 255;
    return srgb <= 0.04045
        ? srgb / 12.92
        : math.pow((srgb + 0.055) / 1.055, 2.4).toDouble();
  }

  final red = linearChannel(value.substring(0, 2));
  final green = linearChannel(value.substring(2, 4));
  final blue = linearChannel(value.substring(4, 6));
  return 0.2126 * red + 0.7152 * green + 0.0722 * blue;
}

enum ColorFamily {
  red,
  orange,
  yellow,
  green,
  turquoise,
  cyan,
  blue,
  violet,
  pinkPurple,
  brown,
  white,
  gray,
  black,
  unspecified,
}

const colorFamilyHueRanges = {
  ColorFamily.red: (345.0, 15.0),
  ColorFamily.orange: (15.0, 40.0),
  ColorFamily.yellow: (40.0, 65.0),
  ColorFamily.green: (65.0, 165.0),
  ColorFamily.turquoise: (165.0, 190.0),
  ColorFamily.cyan: (190.0, 210.0),
  ColorFamily.blue: (210.0, 255.0),
  ColorFamily.violet: (255.0, 290.0),
  ColorFamily.pinkPurple: (290.0, 345.0),
};
ColorFamily classifyFamily(String? hex) {
  final h = hexToHsl(hex);
  if (h == null) return ColorFamily.unspecified;
  final l = h.lightness;
  if (h.saturation < .10 || l < .08 || l > .95) {
    if (l > .95) return ColorFamily.white;
    if (l < .08) return ColorFamily.black;
    return ColorFamily.gray;
  }
  if (l < .40 && (h.hue >= 345 || h.hue < 40)) return ColorFamily.brown;
  for (final e in colorFamilyHueRanges.entries) {
    final (a, b) = e.value;
    if (a > b ? h.hue >= a || h.hue < b : h.hue >= a && h.hue < b) return e.key;
  }
  return ColorFamily.unspecified;
}

bool matchesHexQuery(String? hex, String query) {
  final value = _normalizeHex(hex);
  var needle = query.trim().replaceFirst(RegExp(r'^#'), '').toUpperCase();
  if (needle.length == 3 && RegExp(r'^[0-9A-F]{3}

String? _normalizeHex(String? hex) {
  if (hex == null) return null;
  final v = hex.trim().replaceFirst(RegExp(r'^#'), '').toUpperCase();
  if (v.length == 3 && RegExp(r'^[0-9A-F]{3}$').hasMatch(v))
    return v.split('').map((c) => '$c$c').join();
  if ((v.length == 6 || v.length == 8) && RegExp(r'^[0-9A-F]+$').hasMatch(v))
    return v;
  return null;
}
).hasMatch(needle)) {
    needle = needle.split('').map((channel) => '$channel$channel').join();
  }
  if (needle.isEmpty || !RegExp(r'^[0-9A-F]+

String? _normalizeHex(String? hex) {
  if (hex == null) return null;
  final v = hex.trim().replaceFirst(RegExp(r'^#'), '').toUpperCase();
  if (v.length == 3 && RegExp(r'^[0-9A-F]{3}$').hasMatch(v))
    return v.split('').map((c) => '$c$c').join();
  if ((v.length == 6 || v.length == 8) && RegExp(r'^[0-9A-F]+$').hasMatch(v))
    return v;
  return null;
}
).hasMatch(needle)) {
    return false;
  }
  return value != null && value.startsWith(needle);
}

String? _normalizeHex(String? hex) {
  if (hex == null) return null;
  final v = hex.trim().replaceFirst(RegExp(r'^#'), '').toUpperCase();
  if (v.length == 3 && RegExp(r'^[0-9A-F]{3}$').hasMatch(v))
    return v.split('').map((c) => '$c$c').join();
  if ((v.length == 6 || v.length == 8) && RegExp(r'^[0-9A-F]+$').hasMatch(v))
    return v;
  return null;
}
