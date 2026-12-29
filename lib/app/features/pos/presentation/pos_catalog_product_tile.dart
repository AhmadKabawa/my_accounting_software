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
import 'localization/pos_counter_keys.dart';
import '../domain/pos_final_models.dart';
import '../domain/pos_models.dart';
import 'pos_catalog_preferences.dart';
import 'pos_branch_stock.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';
import 'pos_tile_choices.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'pos_catalog_variant_dialog.dart';

part 'pos_catalog_options.part.dart';
part 'pos_product_choice.part.dart';

class PosCatalogProductTile extends StatefulWidget {
  const PosCatalogProductTile({
    super.key,
    required this.controller,
    required this.item,
    required this.view,
    required this.favorite,
    required this.onFavorite,
    required this.onAdded,
    this.expanded = false,
    this.popup = false,
  });

  final PosController controller;
  final PosCatalogProduct item;
  final PosCatalogView view;
  final bool favorite, expanded, popup;
  final VoidCallback onFavorite, onAdded;

  @override
  State<PosCatalogProductTile> createState() => _ProductTileState();
}

class _ProductTileState extends State<PosCatalogProductTile> {
  PosController get c => widget.controller;
  int get product => widget.item.productId;
  bool get multiple => widget.item.singleVariantId == null;
  bool get branches => c.can('inventory.view_other_branches');
  List<PosProductVariant> rows = [];
  Map<int, String> swatches = {};
  PosProductVariant? active;
  bool adding = false, failed = false;
  final elsewhere = <int, bool>{};

  @override
  void initState() {
    super.initState();
    if (multiple) {
      if (widget.expanded) _load();
    } else {
      _checkBranch(widget.item.singleVariantId!, widget.item.available);
    }
  }

  void _update(VoidCallback change) {
    if (mounted) setState(change);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    if (multiple && !widget.expanded) return _cover(context);
    final title = item.name;
    final image = active?.image ?? item.image;
    final pending = multiple && active == null;
    final price = active == null ? item.priceMin : active!.price;
    final id = active?.variantId ?? item.singleVariantId;
    final stock = active?.available ?? item.available;
    final line = c.basket!.lines.where((l) => l.variant.id == id).firstOrNull;
    final qty = line?.quantity ?? Decimal.zero;
    final out = stock.sign <= 0;
    final remote = branches && elsewhere[id] == true;
    final enough = stock >= qty + Decimal.one;
    final ambiguous =
        active != null &&
        rows
                .where(
                  (r) => r.color == active!.color && r.size == active!.size,
                )
                .length >
            1;
    final enabled =
        !pending &&
        !adding &&
        c.editable &&
        (ambiguous || (price != null && enough));
    final scheme = Theme.of(context).colorScheme;
    void add() => _resolve(ambiguous: ambiguous);
    void lookup() => showBranchStock(context, c, id!, title, choices: rows);

    final stockLabel = out
        ? (remote ? PosKeys.elsewhere : PosKeys.soldOutHere).tr(
            context: context,
          )
        : PosKeys.availableCount.tr(
            context: context,
            namedArgs: {'count': stock.toString()},
          );
    final status = multiple && qty > Decimal.zero && !out
        ? [
            stockLabel,
            PosKeys.inBasketCount.tr(
              context: context,
              namedArgs: {'count': qty.toString()},
            ),
          ].join(' · ')
        : stockLabel;
    final compact = widget.view == PosCatalogView.compact;
    final choice = [
      active?.color,
      active?.size,
    ].whereType<String>().join(' · ');
    final cost = price == null
        ? const AppText(PosKeys.noPrice, type: AppTextType.bodySmall)
        : posMoney(c, Money(price, c.basket!.currency));
    final availability = AppText.raw(
      status,
      type: AppTextType.bodySmall,
      color: out
          ? scheme.error
          : qty.sign > 0
          ? scheme.primary
          : scheme.onSurfaceVariant,
      maxLines: 2,
      useEllipsis: true,
    );
    final options = pending
        ? Center(
            child: failed
                ? AppButton(
                    PosKeys.retry,
                    onPressed: () {
                      setState(() => failed = false);
                      _load();
                    },
                  )
                : const AppLoadingIndicator(),
          )
        : multiple
        ? AbsorbPointer(
            absorbing: adding,
            child: PosTileChoices(
              rows: rows,
              active: active!,
              swatches: swatches,
              onSelect: _select,
              inCart: {
                for (final line in c.basket!.lines)
                  line.variant.id: line.quantity,
              },
            ),
          )
        : compact
        ? null
        : _single(context, qty);
    return AppProductCard(
      uniform: false,
      layout: switch (widget.view) {
        PosCatalogView.images => ProductCardLayout.images,
        PosCatalogView.compact => ProductCardLayout.compact,
        PosCatalogView.list => ProductCardLayout.list,
      },
      onTap: !multiple && enabled ? add : null,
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
        child: image != null && image.isNotEmpty
            ? AppImage.network(
                image,
                semanticsLabel: title,
                fit: BoxFit.contain,
              )
            : const Center(
                child: AppIcon(AppIcons.image, size: AppIconSize.lg),
              ),
      ),
      accessory: widget.popup
          ? AppIconButton(
              AppIcons.close,
              tooltipKey: PosKeys.cancel,
              onPressed: adding ? null : () => Navigator.pop(context),
            )
          : AppIconButton(
              widget.favorite ? AppIcons.star : AppIcons.starOutline,
              tooltipKey: PosKeys.favorites,
              onPressed: widget.onFavorite,
              size: AppButtonSize.small,
            ),
      price: compact
          ? Wrap(
              spacing: context.ui.spacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [cost, availability],
            )
          : cost,
      status: !compact
          ? availability
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                multiple
                    ? AppText.raw(
                        choice.isEmpty
                            ? PosKeys.selectVariant.tr(context: context)
                            : choice,
                        type: AppTextType.titleSmall,
                        maxLines: 1,
                        useEllipsis: true,
                      )
                    : _single(context, qty),
                if (options != null) options,
              ],
            ),
      options: compact ? null : options,
      action: Row(
        children: [
          Expanded(
            child: AppButton(
              ambiguous
                  ? PosKeys.select
                  : out && branches
                  ? PosKeys.otherBranches
                  : !enough && !pending
                  ? PosKeys.lowStock
                  : PosKeys.addItem,
              icon: out && branches ? AppIcons.warehouses : AppIcons.add,
              isLoading: adding,
              size: AppButtonSize.small,
              expand: true,
              variant: qty.sign > 0
                  ? AppButtonVariant.secondary
                  : AppButtonVariant.outlined,
              onPressed: enabled
                  ? add
                  : out && branches && id != null
                  ? lookup
                  : null,
            ),
          ),
          if (!out && branches && id != null)
            AppIconButton(
              AppIcons.warehouses,
              tooltipKey: PosKeys.otherBranches,
              onPressed: lookup,
              size: AppButtonSize.small,
            ),
        ],
      ),
    );
  }

  Widget _single(BuildContext context, Decimal qty) => Semantics(
    liveRegion: true,
    child: Row(
      children: [
        const AppIcon(AppIcons.purchase, size: AppIconSize.sm),
        SizedBox(width: context.ui.spacing.xs),
        Flexible(
          child: AppText.raw(
            PosKeys.inBasketCount.tr(
              context: context,
              namedArgs: {'count': qty.toString()},
            ),
            type: AppTextType.bodySmall,
          ),
        ),
      ],
    ),
  );
}
