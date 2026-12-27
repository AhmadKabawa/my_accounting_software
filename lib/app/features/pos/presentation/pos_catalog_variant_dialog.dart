import 'package:flutter/material.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_branch_stock.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

Future<PosVariant?> choosePosCatalogVariant(
  BuildContext context,
  PosController c,
  PosJson product, {
  PosVariant? current,
}) async {
  final basket = c.basket!;
  final session = c.session;
  bool valid() => !c.isClosed && c.session == session &&
      c.basket?.uuid == basket.uuid &&
      c.basket?.listId == basket.listId &&
      c.basket?.currency == basket.currency;
  final terminal = c.shift!.terminalId;
  final productId = product['product_id'] as int;
  int? id = product['single_variant_id'] as int?;
  if (id == null) {
    final rows = await c.repo.rows('pos_product_variants', {
      'p_terminal': terminal,
      'p_price_list': basket.listId,
      'p_currency': basket.currency,
      'p_product': productId,
    });
    if (!context.mounted || !valid()) return null;
    id = await showDialog<int>(
      context: context,
      builder: (_) => PosVariantPicker(
        title: product['name'].toString(),
        rows: rows,
        controller: c,
        current: current,
      ),
    );
  }
  if (id == null || !valid()) return null;
  // Resolve the selected exact identity through the existing authorized lookup,
  // which carries the warehouse and full server-validated sale-line projection.
  // Never invent those fields from the variant matrix display projection.
  const limit = 60;
  var offset = 0;
  while (true) {
    final candidates = await c.repo.catalog(
      c.session!,
      basket.listId,
      '',
      available: false,
      product: productId,
      invoiceCurrency: basket.currency,
      offset: offset,
    );
    if (!valid()) return null;
    for (final variant in candidates) {
      if (variant.id == id) return variant;
    }
    if (candidates.length < limit) break;
    offset += candidates.length;
  }
  c.notice = PosKeys.notFound;
  c.changed();
  return null;
}

class PosVariantPicker extends StatefulWidget {
  const PosVariantPicker({
    super.key,
    required this.title,
    required this.rows,
    required this.controller,
    this.current,
  });
  final String title;
  final List<PosJson> rows;
  final PosController controller;
  final PosVariant? current;

  @override
  State<PosVariantPicker> createState() => _PickerState();
}

class _PickerState extends State<PosVariantPicker> {
  String _color(PosJson row) => row['color']?.toString() ?? '';
  String? selected;

  String _colorLabel(String color) {
    final name = color.isEmpty ? PosKeys.noColor.tr(context: context) : color;
    final stocked = widget.rows.any(
      (r) => _color(r) == color && posDecimal(r['available']).sign > 0,
    );
    if (stocked) return name;
    return [name, PosKeys.soldOutHere.tr(context: context)].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    final colors = rows.map(_color).toSet();
    final current = rows.where((r) => r['variant_id'] == widget.current?.id);
    final sellable = rows.where(
      (r) => r['price'] != null && posDecimal(r['available']) >= Decimal.one,
    );
    final active = selected ??
        current.map(_color).firstOrNull ??
        sellable.map(_color).firstOrNull ??
        colors.firstOrNull;
    final visible = rows.where((r) => _color(r) == active);
    final gap = context.ui.spacing.xs;
    return AlertDialog(
      title: AppText.raw(widget.title, maxLines: 2, useEllipsis: true),
      content: SizedBox(
        width: AppComponentSize.posShiftWidth.of(context),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (rows.isEmpty) const AppText(PosKeys.noResults),
              if (colors.length > 1 || (active ?? '').isNotEmpty) ...[
                const AppText(PosKeys.color, type: AppTextType.titleSmall),
                SizedBox(height: gap),
                Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final color in colors)
                      Semantics(
                        selected: active == color,
                        child: AppButton.raw(
                          _colorLabel(color),
                          icon: active == color ? AppIcons.check : null,
                          variant: active == color
                              ? AppButtonVariant.primary
                              : AppButtonVariant.outlined,
                          onPressed: () => setState(() => selected = color),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: context.ui.spacing.md),
              ],
              if (visible.any((r) => r['size'] != null))
                const AppText(PosKeys.size, type: AppTextType.titleSmall),
              for (final row in visible) ...[
                SizedBox(height: gap),
                _option(context, row),
              ],
            ],
          ),
        ),
      ),
      actions: [
        AppButton(
          PosKeys.cancel,
          onPressed: () => Navigator.pop(context),
          variant: AppButtonVariant.text,
        ),
      ],
    );
  }

  Widget _option(BuildContext context, PosJson row) {
    final c = widget.controller;
    final id = row['variant_id'] as int;
    final current = widget.current?.id == id;
    final stock = posDecimal(row['available']);
    final price = row['price'];
    final size = row['size']?.toString() ?? '';
    final code = row['barcode']?.toString();
    final label = [
      if (_color(row).isNotEmpty) _color(row),
      size.isEmpty ? PosKeys.noSize.tr(context: context) : size,
      if (code != null && code.isNotEmpty) code else '#$id',
    ].join(' · ');
    final lines = c.basket?.lines ?? const <PosLine>[];
    final inCart = lines.where((l) => l.variant.id == id).firstOrNull;
    final replacing = lines.where((l) => l.variant.id == widget.current?.id).firstOrNull;
    final needed = (inCart?.quantity ?? Decimal.zero) +
        (replacing?.quantity ?? Decimal.one);
    final enough = current ? stock >= (inCart?.quantity ?? Decimal.one) : stock >= needed;
    final enabled = c.editable && !current && price != null && enough;
    void choose() => Navigator.pop(context, id);
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      selected: current,
      padding: AppSpacing.sm,
      onTap: enabled ? choose : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText.raw(label, type: AppTextType.titleSmall),
          Wrap(
            spacing: context.ui.spacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (price != null && c.basket != null)
                posMoney(c, Money.fromRaw(price, c.basket!.currency))
              else
                const AppText(PosKeys.noPrice),
              if (stock.sign <= 0)
                AppText(PosKeys.soldOutHere, color: scheme.error)
              else ...[
                const AppText(PosKeys.stock),
                AppText.raw(stock.toString()),
                if (!enough) AppText(PosKeys.lowStock, color: scheme.error),
              ],
              if (current)
                AppText(PosKeys.currentOption, color: scheme.primary)
              else
                AppButton(
                  widget.current == null ? PosKeys.addItem : PosKeys.select,
                  onPressed: enabled ? choose : null,
                  size: AppButtonSize.small,
                ),
              if (c.can('inventory.view_other_branches'))
                AppButton(
                  PosKeys.otherBranches,
                  icon: AppIcons.warehouses,
                  variant: AppButtonVariant.text,
                  size: AppButtonSize.small,
                  onPressed: () => showBranchStock(context, c, id, label),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Resolves exclusively a server-confirmed barcode match, never a fuzzy result.
Future<bool> submitPosCatalogQuery(
  BuildContext context,
  PosController c,
  String value,
) async {
  try {
    final results = await c.repo.rows('pos_catalog_products', {
      'p_terminal': c.shift!.terminalId,
      'p_price_list': c.basket!.listId,
      'p_currency': c.basket!.currency,
      'p_query': ScanInputNormalizer.normalize(value),
      'p_category': null,
      'p_only_available': false,
      'p_sort': 'NAME',
      'p_limit': 60,
      'p_offset': 0,
    });
    if (!context.mounted) return false;
    final matches = results
        .where((row) => row['matched_variant_id'] != null)
        .toList();
    if (matches.length != 1) return false;
    final variant = await choosePosCatalogVariant(context, c, {
      ...matches.single,
      'single_variant_id': matches.single['matched_variant_id'],
    });
    return variant != null && await c.add(variant);
  } catch (e) {
    c.report(e);
    return false;
  }
}
