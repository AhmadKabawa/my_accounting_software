import 'package:flutter/material.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_product_card.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_catalog_preferences.dart';
import 'pos_branch_stock.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';
import 'pos_catalog_variant_dialog.dart';

class PosCatalogProductTile extends StatefulWidget {
  const PosCatalogProductTile({
    super.key,
    required this.controller,
    required this.item,
    required this.view,
    required this.favorite,
    required this.onFavorite,
    required this.onAdded,
  });

  final PosController controller;
  final PosJson item;
  final PosCatalogView view;
  final bool favorite;
  final VoidCallback onFavorite, onAdded;

  @override
  State<PosCatalogProductTile> createState() => _ProductTileState();
}

class _ProductTileState extends State<PosCatalogProductTile> {
  bool loading = false;

  List<PosJson>? options;
  bool failed = false;

  Future<void> _open(bool inspectOnly, {int? choice}) async {
    final c = widget.controller;
    if (loading || !c.editable) return;
    if (choice == null && options != null) {
      setState(() => options = null);
      return;
    }
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final item = widget.item;
      final id = item['single_variant_id'] as int?;
      if (inspectOnly && id != null) {
        await showBranchStock(context, c, id, item['name'].toString());
        return;
      }
      if (id == null && choice == null) {
        final rows = await loadPosOptions(c, item['product_id'] as int);
        if (mounted) options = rows;
        return;
      }
      final selected = await choosePosCatalogVariant(context, c, {
        ...item,
        if (choice != null) 'single_variant_id': choice,
      });
      if (mounted && selected != null && await c.add(selected) && mounted) {
        options = null;
        widget.onAdded();
      }
    } catch (e) {
      failed = true;
      c.report(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final item = widget.item;
    final title = item['name'].toString();
    final stock = posDecimal(item['available']);
    final image = item['image'];
    final min = item['price_min'], max = item['price_max'];
    final currency = c.basket!.currency;
    final multiple = item['single_variant_id'] == null;
    final quantity = c.basket!.lines
        .where((line) => line.variant.productId == item['product_id'])
        .fold(Decimal.zero, (sum, line) => sum + line.quantity);
    final inspect = !multiple && (stock < quantity + Decimal.one || min == null);
    final branches = c.can('inventory.view_other_branches');
    final enabled = c.editable && !loading && (!inspect || branches);
    final scheme = Theme.of(context).colorScheme;
    final label = options != null
        ? PosKeys.hideOptions.tr(context: context)
        : failed
        ? PosKeys.retry.tr(context: context)
        : multiple
        ? PosKeys.variantsCount.tr(
            context: context,
            namedArgs: {'count': item['variant_count'].toString()},
          )
        : (inspect
                  ? (branches
                        ? PosKeys.otherBranches
                        : min == null
                        ? PosKeys.noPrice
                        : PosKeys.lowStock)
                  : PosKeys.addItem)
              .tr(context: context);
    void open() => _open(inspect);

    return AppProductCard(
      layout: switch (widget.view) {
        PosCatalogView.images => ProductCardLayout.images,
        PosCatalogView.compact => ProductCardLayout.compact,
        PosCatalogView.list => ProductCardLayout.list,
      },
      onTap: enabled && options == null ? open : null,
      title: Tooltip(
        message: title,
        child: AppText.raw(
          title,
          type: AppTextType.titleSmall,
          maxLines: 2,
          useEllipsis: true,
        ),
      ),
      media: ColoredBox(
        color: scheme.surfaceContainerLow,
        child: image is String && image.isNotEmpty
            ? AppImage.network(image, semanticsLabel: title, fit: BoxFit.contain)
            : const Center(child: AppIcon(AppIcons.image, size: AppIconSize.lg)),
      ),
      accessory: AppIconButton(
        widget.favorite ? AppIcons.star : AppIcons.starOutline,
        tooltipKey: PosKeys.favorites,
        onPressed: widget.onFavorite,
        variant: AppButtonVariant.text,
        size: AppButtonSize.small,
      ),
      status: _StockSummary(
        stock: stock,
        quantity: quantity,
        multiple: multiple,
      ),
      options: options == null
          ? null
          : AbsorbPointer(
              absorbing: loading,
              child: PosVariantPicker(
                title: title,
                rows: options!,
                controller: c,
                onPick: (id) => _open(false, choice: id),
              ),
            ),
      price: min == null
          ? const AppText(PosKeys.noPrice, type: AppTextType.bodySmall)
          : Wrap(
              spacing: context.ui.spacing.xs,
              children: [
                posMoney(c, Money.fromRaw(min, currency)),
                if (max != null && posDecimal(max) != posDecimal(min)) ...[
                  const AppText.raw('–'),
                  posMoney(c, Money.fromRaw(max, currency)),
                ],
              ],
            ),
      action: AppButton.raw(
        label,
        icon: multiple
            ? (options == null ? AppIcons.expand : AppIcons.collapse)
            : inspect
            ? (branches ? AppIcons.warehouses : AppIcons.warning)
            : AppIcons.add,
        isLoading: loading,
        variant: inspect || options != null
            ? AppButtonVariant.outlined
            : AppButtonVariant.primary,
        onPressed: enabled ? open : null,
      ),
    );
  }
}

class _StockSummary extends StatelessWidget {
  const _StockSummary({
    required this.stock,
    required this.quantity,
    required this.multiple,
  });

  final Decimal stock, quantity;
  final bool multiple;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final empty = stock.sign <= 0;
    final gap = context.ui.spacing.xs;
    final stockLabel = multiple ? PosKeys.localTotal : PosKeys.availableCount;
    return Wrap(
      spacing: gap,
      runSpacing: gap,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        AppIcon(
          empty ? AppIcons.warning : AppIcons.warehouses,
          size: AppIconSize.sm,
          tone: empty ? AppIconTone.danger : AppIconTone.neutral,
        ),
        AppText.raw(
          empty
              ? PosKeys.soldOutHere.tr(context: context)
              : stockLabel.tr(
                  context: context,
                  namedArgs: {'count': stock.toString()},
                ),
          type: AppTextType.bodySmall,
          color: empty ? scheme.error : scheme.onSurfaceVariant,
        ),
        if (quantity > Decimal.zero)
          Semantics(
            liveRegion: true,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: const StadiumBorder(),
                color: scheme.secondaryContainer,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.ui.spacing.sm,
                  vertical: gap,
                ),
                child: AppText.raw(
                  PosKeys.inBasketCount.tr(
                    context: context,
                    namedArgs: {'count': quantity.toString()},
                  ),
                  color: scheme.onSecondaryContainer,
                  type: AppTextType.bodySmall,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
