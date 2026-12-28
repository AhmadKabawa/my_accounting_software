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

part 'pos_variant_picker.part.dart';

Future<List<PosJson>> loadPosOptions(PosController c, int productId) =>
    c.repo.rows('pos_product_variants', {
      'p_terminal': c.shift!.terminalId,
      'p_price_list': c.basket!.listId,
      'p_currency': c.basket!.currency,
      'p_product': productId,
    });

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
  final productId = product['product_id'] as int;
  int? id = product['single_variant_id'] as int?;
  if (id == null) {
    final rows = await loadPosOptions(c, productId);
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
