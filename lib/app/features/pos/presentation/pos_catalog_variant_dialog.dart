import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

Future<PosVariant?> choosePosCatalogVariant(
  BuildContext context,
  PosController c,
  PosJson product,
) async {
  final basket = c.basket!;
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
    if (!context.mounted) return null;
    if (rows.length == 1) {
      id = rows.single['variant_id'] as int;
    } else {
      id = await showDialog<int>(
        context: context,
        builder: (_) => _VariantMatrix(
          title: product['name'].toString(),
          rows: rows,
          controller: c,
        ),
      );
    }
  }
  if (id == null ||
      c.basket?.uuid != basket.uuid ||
      c.basket?.listId != basket.listId ||
      c.basket?.currency != basket.currency) {
    return null;
  }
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
    if (c.basket?.uuid != basket.uuid ||
        c.basket?.listId != basket.listId ||
        c.basket?.currency != basket.currency)
      return null;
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

class _VariantMatrix extends StatelessWidget {
  const _VariantMatrix({
    required this.title,
    required this.rows,
    required this.controller,
  });
  final String title;
  final List<PosJson> rows;
  final PosController controller;

  @override
  Widget build(BuildContext context) {
    final colors = rows.map((row) => row['color']?.toString() ?? '').toSet();
    final sizes = rows.map((row) => row['size']?.toString() ?? '').toSet();
    return AlertDialog(
      title: AppText.raw(title),
      content: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              TableRow(
                children: [
                  const AppText(PosKeys.color),
                  for (final size in sizes)
                    Padding(
                      padding: EdgeInsets.all(context.ui.spacing.xs),
                      child: AppText.raw(size),
                    ),
                ],
              ),
              for (final color in colors)
                TableRow(
                  children: [
                    AppText.raw(color),
                    for (final size in sizes)
                      _cell(
                        context,
                        rows
                            .where(
                              (row) =>
                                  (row['color']?.toString() ?? '') == color &&
                                  (row['size']?.toString() ?? '') == size,
                            )
                            .toList(),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
      actions: [
        AppButton(
          PosKeys.cancel,
          onPressed: () => Navigator.pop(context),
          variant: AppButtonVariant.outlined,
        ),
      ],
    );
  }

  Widget _cell(BuildContext context, List<PosJson> matches) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final row in matches)
        Padding(
          padding: EdgeInsets.all(context.ui.spacing.xs),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppButton.raw(
                row['available'].toString(),
                onPressed:
                    row['price'] == null ||
                        posDecimal(row['available']).sign <= 0
                    ? null
                    : () => Navigator.pop(context, row['variant_id'] as int),
                variant: AppButtonVariant.outlined,
              ),
              if (row['price'] != null)
                posMoney(
                  controller,
                  Money.fromRaw(row['price'], controller.basket!.currency),
                )
              else
                const AppText(PosKeys.noPrice),
            ],
          ),
        ),
    ],
  );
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
