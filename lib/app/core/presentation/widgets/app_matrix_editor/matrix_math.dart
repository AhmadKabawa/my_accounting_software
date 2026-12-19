import 'package:accounting_software/app/core/foundation/money/money_decimal_math.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';

/// Exact decimal arithmetic on plain text values (no `double`), used by the
/// bulk `add` and `percent` operations. Results never go below zero.
abstract final class MatrixMath {
  static const int _radix = 10;
  static const int _hundred = 100;

  static final RegExp _number = RegExp(r'^(-?)(\d+)(?:\.(\d+))?$');
  static final RegExp _nonNegative = RegExp(r'^\d+(?:\.\d+)?$');

  static bool isNonNegativeNumber(String text) => _nonNegative.hasMatch(text);

  static bool isNumber(String text) => _number.hasMatch(text);

  /// Signed [text] as (unscaled, scale): "-1.25" -> (-125, 2).
  static ({BigInt unscaled, int scale})? parse(String text) {
    final match = _number.firstMatch(text.trim());
    if (match == null) return null;
    final fraction = match.group(3) ?? '';
    final unscaled = BigInt.parse('${match.group(2)}$fraction');
    return (
      unscaled: match.group(1) == '-' ? -unscaled : unscaled,
      scale: fraction.length,
    );
  }

  static BigInt _pow10(int exponent) => BigInt.from(_radix).pow(exponent);

  /// `numerator / denominator` rounded half-up to [digits] decimals, as text.
  static String format(BigInt numerator, BigInt denominator, int digits) {
    final clamped = numerator.isNegative ? BigInt.zero : numerator;
    final scaled = MoneyDecimalMath.roundFraction(
      clamped * _pow10(digits),
      denominator,
      MoneyRoundingMethod.halfUp,
    );
    if (digits == 0) return scaled.toString();
    final padded = scaled.toString().padLeft(digits + 1, '0');
    final split = padded.length - digits;
    return '${padded.substring(0, split)}.${padded.substring(split)}';
  }

  /// [current] + [delta] (delta may be negative). Null when either is invalid.
  static String? add(String current, String delta, {required int digits}) {
    final a = parse(current);
    final b = parse(delta);
    if (a == null || b == null || a.unscaled.isNegative) return null;
    final scale = a.scale > b.scale ? a.scale : b.scale;
    final left = a.unscaled * _pow10(scale - a.scale);
    final right = b.unscaled * _pow10(scale - b.scale);
    return format(left + right, _pow10(scale), digits);
  }

  /// [current] changed by [percent] percent (negative lowers it).
  static String? percent(
    String current,
    String percent, {
    required int digits,
  }) {
    final a = parse(current);
    final p = parse(percent);
    if (a == null || p == null || a.unscaled.isNegative) return null;
    final hundred = BigInt.from(_hundred);
    final factor = hundred * _pow10(p.scale) + p.unscaled;
    final denominator = hundred * _pow10(p.scale) * _pow10(a.scale);
    return format(a.unscaled * factor, denominator, digits);
  }
}
