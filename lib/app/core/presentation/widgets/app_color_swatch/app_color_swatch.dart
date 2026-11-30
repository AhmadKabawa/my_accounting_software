import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/validation/hex_color.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/helper/responsive_helper.dart';

/// A round color sample (C26) for a `#RRGGBB[AA]` value.
///
/// The ring uses the control outline so very light colors (white on white)
/// keep at least 3:1 contrast. A missing or invalid value draws an empty ring.
///
/// Display only (no [onTap]): color alone carries no meaning, so always show
/// the color's name next to it; the swatch is hidden from screen readers.
///
/// Selectable (with [onTap]): behaves as a button named [semanticLabel], and
/// [selected] draws a thicker primary ring, so the state is not color-only.
///
/// [AppColorSwatch.split] draws a multi-color product (for example a
/// two-tone shoe) as equal slices, starting from the top, in the given order.
/// A null or invalid entry leaves its slice empty.
class AppColorSwatch extends StatelessWidget {
  const AppColorSwatch({
    super.key,
    required this.hex,
    this.size = AppIconSize.md,
    this.onTap,
    this.selected = false,
    this.semanticLabel,
  }) : hexes = null,
       assert(onTap == null || semanticLabel != null);

  const AppColorSwatch.split({
    super.key,
    required List<String?> this.hexes,
    this.size = AppIconSize.md,
    this.onTap,
    this.selected = false,
    this.semanticLabel,
  }) : hex = null,
       assert(onTap == null || semanticLabel != null);

  final String? hex;

  /// Parts of a composite color; null for a single-color swatch.
  final List<String?>? hexes;
  final AppIconSize size;
  final VoidCallback? onTap;
  final bool selected;

  /// Required for a selectable swatch: its accessible name.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dimension = size.of(context);
    final ring = selected ? AppBorderWidth.thick : AppBorderWidth.thin;
    final border = Border.all(
      color: selected ? scheme.primary : scheme.outline,
      width: ring.of(context),
    );
    final parts = hexes;

    final Widget circle;
    if (parts == null) {
      final argb = HexColor.toArgb(hex);
      circle = SizedBox.square(
        dimension: dimension,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: argb == null ? null : Color(argb),
            border: border,
          ),
        ),
      );
    } else {
      circle = SizedBox.square(
        dimension: dimension,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(shape: BoxShape.circle, border: border),
          child: ClipOval(
            child: CustomPaint(
              painter: _SplitSwatchPainter([
                for (final part in parts) _colorOf(part),
              ]),
            ),
          ),
        ),
      );
    }

    if (onTap == null) return ExcludeSemantics(child: circle);

    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: true,
      child: InkResponse(onTap: onTap, radius: dimension, child: circle),
    );
  }

  static Color? _colorOf(String? hex) {
    final argb = HexColor.toArgb(hex);
    return argb == null ? null : Color(argb);
  }
}

class _SplitSwatchPainter extends CustomPainter {
  const _SplitSwatchPainter(this.colors);

  final List<Color?> colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (colors.isEmpty) return;
    final rect = Offset.zero & size;
    final sweep = 2 * math.pi / colors.length;
    for (var i = 0; i < colors.length; i++) {
      final color = colors[i];
      if (color == null) continue;
      canvas.drawArc(
        rect,
        -math.pi / 2 + sweep * i,
        sweep,
        true,
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SplitSwatchPainter oldDelegate) =>
      !listEquals(oldDelegate.colors, colors);
}
