import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import '../domain/pos_models.dart';
import 'pos_cart_product.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

part 'pos_cart_line.part.dart';

class PosCart extends StatelessWidget {
  const PosCart({
    super.key,
    required this.controller,
    required this.selected,
    required this.onSelected,
    required this.onQuantity,
    required this.onDiscount,
    required this.onStock,
    required this.onRemove,
    required this.onVariant,
  });
  final PosController controller;
  final int selected;
  final ValueChanged<int> onSelected,
      onQuantity,
      onDiscount,
      onStock,
      onRemove,
      onVariant;
  @override
  Widget build(BuildContext context) {
    final c = controller;
    final lines = c.basket!.lines;
    if (lines.isEmpty) {
      return const Center(
        child: AppEmptyState(
          icon: AppIcons.scan,
          titleKey: PosKeys.cart,
          descriptionKey: PosKeys.empty,
          compact: true,
        ),
      );
    }
    final adapter = sl.isRegistered<ProductLineDocumentAdapter>()
        ? sl<ProductLineDocumentAdapter>()
        : null;
    final groups = <Object, List<int>>{};
    for (final (index, line) in lines.indexed) {
      final productId = line.variant.productId;
      final key = adapter != null && productId != null && productId > 0
          ? productId
          : (index,);
      (groups[key] ??= []).add(index);
    }
    final entries = groups.entries.toList(growable: false);
    return AppMoneyDisplayBatch(
      amounts: [
        for (final line in lines) ...[line.variant.price!, line.total],
        c.basket!.estimate,
      ],
      kind: AppMoneyBatchKind.price,
      child: ListView.builder(
        primary: false,
        itemCount: entries.length,
        itemBuilder: (context, index) {
          final entry = entries[index];
          final indexes = entry.value;
          if (indexes.length == 1 || adapter == null) {
            return _line(context, indexes.single, lines[indexes.single]);
          }
          return PosCartProduct(
            key: ValueKey((c.basket!.uuid, entry.key)),
            adapter: adapter,
            controller: c,
            lines: [for (final i in indexes) lines[i]],
            selected: indexes.contains(selected) ? selected : null,
            details: (context) => [
              for (final i in indexes)
                _line(context, i, lines[i], showTitle: false),
            ],
          );
        },
      ),
    );
  }
}
