import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/colors/domain/color_hue.dart';

String _hexAtHue(double hue, {double saturation = 1, double lightness = .5}) {
  final chroma = (1 - (2 * lightness - 1).abs()) * saturation;
  final section = hue / 60;
  final x = chroma * (1 - (section % 2 - 1).abs());
  final (red, green, blue) = switch (section.floor()) {
    0 => (chroma, x, 0.0),
    1 => (x, chroma, 0.0),
    2 => (0.0, chroma, x),
    3 => (0.0, x, chroma),
    4 => (x, 0.0, chroma),
    _ => (chroma, 0.0, x),
  };
  final match = lightness - chroma / 2;
  String channel(double value) =>
      ((value + match) * 255).round().toRadixString(16).padLeft(2, '0');
  return '#${channel(red)}${channel(green)}${channel(blue)}'.toUpperCase();
}

void main() {
  group('hexToHsl', () {
    test('normalizes six and three digit HEX values', () {
      expect(hexToHsl('#FF0000')!.hue, closeTo(0, .01));
      expect(hexToHsl('f00')!.saturation, closeTo(1, .01));
      expect(hexToHsl('00FF00')!.hue, closeTo(120, .01));
    });

    test('accepts alpha HEX and rejects malformed values', () {
      expect(hexToHsl('#FF000080')!.hue, closeTo(0, .01));
      expect(hexToHsl('invalid'), isNull);
      expect(hexToHsl('#12'), isNull);
      expect(hexToHsl(null), isNull);
    });
  });

  group('relativeLuminance', () {
    test('orders lightness using WCAG relative luminance', () {
      expect(relativeLuminance('#FFFFFF'), closeTo(1, 0.0001));
      expect(relativeLuminance('#000000'), closeTo(0, 0.0001));
      expect(relativeLuminance('#FF0000'), closeTo(0.2126, 0.0001));
      expect(relativeLuminance('#fff'), closeTo(1, 0.0001));
    });

    test('ignores alpha and rejects missing or invalid HEX', () {
      expect(
        relativeLuminance('#FFFFFF80'),
        closeTo(relativeLuminance('#FFFFFF')!, 0.0001),
      );
      expect(relativeLuminance(null), isNull);
      expect(relativeLuminance('invalid'), isNull);
    });
  });

  group('classifyFamily', () {
    test('classifies chromatic and warm brown colors', () {
      expect(classifyFamily('#FF0000'), ColorFamily.red);
      expect(classifyFamily('#FF8800'), ColorFamily.orange);
      expect(classifyFamily('#006600'), ColorFamily.green);
      expect(classifyFamily('#663300'), ColorFamily.brown);
      expect(classifyFamily('#00BFFF'), ColorFamily.cyan);
      expect(classifyFamily('#0000FF'), ColorFamily.blue);
    });

    test('classifies neutral extremes and missing values', () {
      expect(classifyFamily('#FFFFFF'), ColorFamily.white);
      expect(classifyFamily('#000000'), ColorFamily.black);
      expect(classifyFamily('#808080'), ColorFamily.gray);
      expect(classifyFamily(null), ColorFamily.unspecified);
      expect(classifyFamily('not-hex'), ColorFamily.unspecified);
    });
  });

  test('classifies every documented Hue boundary into the next band', () {
    final cases = <(double, ColorFamily)>[
      (344.5, ColorFamily.pinkPurple),
      (345.5, ColorFamily.red),
      (14.5, ColorFamily.red),
      (15.5, ColorFamily.orange),
      (39.5, ColorFamily.orange),
      (40.5, ColorFamily.yellow),
      (64.5, ColorFamily.yellow),
      (65.5, ColorFamily.green),
      (164.5, ColorFamily.green),
      (165.5, ColorFamily.turquoise),
      (189.5, ColorFamily.turquoise),
      (190.5, ColorFamily.cyan),
      (209.5, ColorFamily.cyan),
      (210.5, ColorFamily.blue),
      (254.5, ColorFamily.blue),
      (255.5, ColorFamily.violet),
      (289.5, ColorFamily.violet),
      (290.5, ColorFamily.pinkPurple),
    ];

    for (final (hue, family) in cases) {
      expect(classifyFamily(_hexAtHue(hue)), family, reason: 'Hue $hue');
    }
  });

  test('uses neutral thresholds before chromatic Hue bands', () {
    expect(classifyFamily(_hexAtHue(120, saturation: .09)), ColorFamily.gray);
    expect(classifyFamily('#141414'), ColorFamily.black);
    expect(classifyFamily('#F7F7F7'), ColorFamily.white);
  });

  group('matchesHexQuery', () {
    test('matches case-insensitive prefixes with optional hash', () {
      expect(matchesHexQuery('#FF0000', '#FF'), isTrue);
      expect(matchesHexQuery('ff0000', 'ff00'), isTrue);
      expect(matchesHexQuery('f00', 'FF'), isTrue);
      expect(matchesHexQuery('#FF0000', 'f00'), isTrue);
      expect(matchesHexQuery('ff0000', '#F00'), isTrue);
      expect(matchesHexQuery('#00FF00', 'ff'), isFalse);
    });

    test('rejects empty and malformed queries', () {
      expect(matchesHexQuery('#FF0000', ''), isFalse);
      expect(matchesHexQuery('#FF0000', '##F'), isFalse);
      expect(matchesHexQuery(null, 'F'), isFalse);
    });
  });
}
