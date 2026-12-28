import 'package:flutter/material.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/validation/hex_color.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_product_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_final_models.dart';

class PosTileChoices extends StatelessWidget {
  const PosTileChoices({
    super.key,
    required this.rows,
    required this.active,
    required this.swatches,
    required this.onSelect,
    this.inCart = const {},
  });

  final List<PosProductVariant> rows;
  final Map<int, Decimal> inCart;
  bool _available(PosProductVariant v) =>
      sellable(v) &&
      v.available >= (inCart[v.variantId] ?? Decimal.zero) + Decimal.one;
  final PosProductVariant active;
  final Map<int, String> swatches;
  final ValueChanged<PosProductVariant> onSelect;

  static bool sellable(PosProductVariant row) =>
      row.price != null && row.available.sign > 0;

  static PosProductVariant initial(List<PosProductVariant> rows) =>
      rows.where(sellable).firstOrNull ?? rows.first;

  @override
  Widget build(BuildContext context) {
    final unit = AppProductCard.band(context);
    final gap = context.ui.spacing.xs;
    final colors = rows.map((r) => r.color).toSet();
    final sizes = rows.map((r) => r.size).toSet();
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
              _swatch(context, color, rows.where((r) => r.color == color)),
          ]),
        if (sizes.length > 1 || sizes.first != null)
          strip([
            for (final size in sizes)
              _size(
                context,
                size,
                rows
                    .where((r) => r.color == active.color && r.size == size)
                    .firstOrNull,
              ),
          ]),
      ],
    );
  }

  Widget _swatch(
    BuildContext context,
    String? color,
    Iterable<PosProductVariant> group,
  ) {
    final label = (color?.trim() ?? '').isEmpty
        ? PosKeys.noColor.tr(context: context)
        : color!;
    final selected = active.color == color;
    final hex = swatches[group.first.variantId] ?? group.first.swatchHex;
    void select() {
      final same = group.where((r) => r.size == active.size);
      onSelect(
        same.where(_available).firstOrNull ??
            group.where(_available).firstOrNull ??
            same.firstOrNull ??
            group.first,
      );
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
                variant: selected
                    ? AppButtonVariant.primary
                    : AppButtonVariant.outlined,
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

  Widget _size(BuildContext context, String? size, PosProductVariant? row) {
    final selected = active.size == size;
    final label = size ?? PosKeys.noSize.tr(context: context);
    final enabled = row != null && _available(row);
    return Semantics(
      selected: selected,
      child: Tooltip(
        message: enabled
            ? label
            : (row == null
                      ? PosKeys.missingCombination
                      : row.price == null
                      ? PosKeys.noPrice
                      : PosKeys.soldOutHere)
                  .tr(context: context),
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: AppButton.raw(
            label,
            key: ValueKey('pos.size.$size'),
            onPressed: enabled ? () => onSelect(row) : null,
            size: AppButtonSize.small,
            variant: enabled && selected
                ? AppButtonVariant.primary
                : AppButtonVariant.outlined,
          ),
        ),
      ),
    );
  }
}
