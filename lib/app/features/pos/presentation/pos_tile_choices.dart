import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/validation/hex_color.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_product_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';

/// Supplement the authorized POS rows only with the colour of the exact ID.
/// Product context is optional for cashiers without catalog read permissions.
Future<Map<int, String>> posSwatches(PosController c, int product) async {
  try {
    final data = await c.repo.rpc('get_product_context', {'p_product': product});
    final byColor = {
      for (final color in posRows(data['colors']))
        color['id']: color['swatch_hex']?.toString(),
    };
    return {
      for (final row in posRows(data['variants']))
        if (byColor[row['color_id']] case final String hex)
          (row['id'] as int): hex,
    };
  } catch (_) {
    return const {};
  }
}

class PosTileChoices extends StatelessWidget {
  const PosTileChoices({
    super.key,
    required this.rows,
    required this.active,
    required this.swatches,
    required this.onSelect,
    required this.onAmbiguous,
  });

  final List<PosJson> rows;
  final PosJson active;
  final Map<int, String> swatches;
  final ValueChanged<PosJson> onSelect;
  final VoidCallback onAmbiguous;

  static bool sellable(PosJson row) =>
      row['price'] != null && posDecimal(row['available']).sign > 0;

  static PosJson initial(List<PosJson> rows) =>
      rows.where(sellable).firstOrNull ?? rows.first;

  void _pick(PosJson row) {
    final duplicates = rows.where(
      (v) => v['color'] == row['color'] && v['size'] == row['size'],
    );
    if (duplicates.length > 1) {
      onAmbiguous();
    } else {
      onSelect(row);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = AppProductCard.band(context);
    final gap = context.ui.spacing.xs;
    final colors = rows.map((r) => r['color']).toSet();
    final sizes = rows.map((r) => r['size']).toSet();
    Widget strip(List<Widget> items) => SizedBox(
      height: unit,
      child: ListView.separated(
        primary: false,
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => SizedBox(width: gap),
        itemBuilder: (_, index) => Center(child: items[index]),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (colors.length > 1 || colors.first != null)
          strip([
            for (final color in colors)
              _swatch(context, color, rows.where((r) => r['color'] == color)),
          ]),
        if (sizes.length > 1 || sizes.first != null)
          strip([
            for (final size in sizes)
              _size(context, size, rows.where(
                (r) => r['color'] == active['color'] && r['size'] == size,
              ).firstOrNull),
          ]),
      ],
    );
  }

  Widget _swatch(BuildContext context, Object? color, Iterable<PosJson> group) {
    final label = (color?.toString().trim() ?? '').isEmpty
        ? PosKeys.noColor.tr(context: context)
        : color.toString();
    final selected = active['color'] == color;
    final hex = swatches[group.first['variant_id']] ??
        group.first['swatch_hex']?.toString();
    void select() {
      final same = group.where((r) => r['size'] == active['size']);
      _pick(same.where(sellable).firstOrNull ??
          group.where(sellable).firstOrNull ?? same.firstOrNull ?? group.first);
    }

    return Tooltip(
      message: label,
      child: HexColor.toArgb(hex) == null
          ? Semantics(
              label: label,
              selected: selected,
              child: AppButton.raw(
                label.characters.take(2).join(),
                onPressed: select,
                size: AppButtonSize.small,
                variant: selected ? AppButtonVariant.primary : AppButtonVariant.outlined,
              ),
            )
          : SizedBox.square(
              dimension: AppComponentSize.posRow.of(context),
              child: Center(
                child: AppColorSwatch(
                  hex: hex,
                  size: AppIconSize.lg,
                  selected: selected,
                  onTap: select,
                  semanticLabel: label,
                ),
              ),
            ),
    );
  }

  Widget _size(BuildContext context, Object? size, PosJson? row) {
    final selected = active['size'] == size;
    final label = size?.toString() ?? PosKeys.noSize.tr(context: context);
    final enabled = row != null && sellable(row);
    return Semantics(
      selected: selected,
      child: Tooltip(
        message: enabled
            ? label
            : (row == null
                  ? PosKeys.missingCombination
                  : row['price'] == null
                  ? PosKeys.noPrice
                  : PosKeys.soldOutHere).tr(context: context),
        child: AppButton.raw(
          label,
          key: ValueKey('pos.size.$size'),
          onPressed: enabled ? () => _pick(row) : null,
          size: AppButtonSize.small,
          variant: selected ? AppButtonVariant.primary : AppButtonVariant.outlined,
        ),
      ),
    );
  }
}
