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
import '../domain/pos_final_models.dart';
import '../domain/pos_models.dart';
import 'pos_catalog_preferences.dart';
import 'pos_branch_stock.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';
import 'pos_tile_choices.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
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
    this.interactive = true,
  });

  final PosController controller;
  final PosCatalogProduct item;
  final PosCatalogView view;
  final bool favorite, interactive;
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
  int _interactionRevision = 0;
  final elsewhere = <int, bool>{};

  @override
  void initState() {
    super.initState();
    if (multiple) {
      _load();
    } else {
      _checkBranch(widget.item.singleVariantId!, widget.item.available);
    }
  }

  @override
  void didUpdateWidget(covariant PosCatalogProductTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.interactive && !widget.interactive) _interactionRevision++;
  }

  Future<void> _load() async {
    try {
      final result = await loadPosOptions(c, product);
      if (!mounted) return;
      if (result.isEmpty) {
        setState(() => failed = true);
        return;
      }
      rows = result;
      final match = widget.item.matchedVariantId;
      _select(rows.where((r) => r.variantId == match).firstOrNull ??
          PosTileChoices.initial(rows));
      if (rows.any((r) => r.color != null && r.swatchHex == null)) {
        final colors = await c.repo.catalogSwatchColors(product)
            .onError((_, _) => const <int, String>{});
        if (mounted) setState(() => swatches = colors);
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  void _select(PosProductVariant row) {
    setState(() => active = row);
    _checkBranch(row.variantId, row.available);
  }

  Future<void> _checkBranch(int id, Decimal available) async {
    if (!branches || elsewhere.containsKey(id) ||
        available.sign > 0) return;
    final branch = c.access.state.selectedBranchId;
    try {
      final stock = await c.repo.rows('branch_stock_lookup', {
        'p_variant': id,
        'p_current_branch': branch,
      });
      if (!mounted || !branches || c.access.state.selectedBranchId != branch) return;
      setState(() {
        elsewhere[id] = stock.any(
          (r) => posDecimal(r['quantity_available']).sign > 0,
        );
      });
    } catch (_) {
      // Unknown is different from zero. The lookup button supports retry.
    }
  }

  Future<void> _resolve({bool ambiguous = false}) async {
    if (adding || !c.editable || !widget.interactive) return;
    final revision = _interactionRevision;
    setState(() => adding = true);
    try {
      final chosen = await choosePosCatalogVariant(
        context, c, productId: product, title: widget.item.name,
        preferredVariantId: ambiguous ? null : active?.variantId ?? widget.item.singleVariantId,
      );
      if (mounted && widget.interactive && revision == _interactionRevision &&
          chosen != null && await c.add(chosen) && mounted) {
        widget.onAdded();
      }
    } catch (e) {
      c.report(e);
    } finally {
      if (mounted) setState(() => adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final title = item.name;
    final image = item.image;
    final pending = multiple && active == null;
    final price = active == null ? item.priceMin : active!.price;
    final id = active?.variantId ?? item.singleVariantId;
    final stock = active?.available ?? item.available;
    final line = c.basket!.lines.where((l) => l.variant.id == id).firstOrNull;
    final qty = line?.quantity ?? Decimal.zero;
    final out = stock.sign <= 0;
    final remote = branches && elsewhere[id] == true;
    final enough = stock >= qty + Decimal.one;
    final ambiguous = active != null && rows.where(
      (r) => r.color == active!.color && r.size == active!.size,
    ).length > 1;
    final enabled = widget.interactive && !pending && !adding && c.editable &&
        (ambiguous || (price != null && enough));
    final scheme = Theme.of(context).colorScheme;
    void add() => _resolve(ambiguous: ambiguous);
    void lookup() => showBranchStock(context, c, id!, title, choices: rows);

    final stockLabel = out
        ? (remote ? PosKeys.elsewhere : PosKeys.soldOutHere).tr(context: context)
        : PosKeys.availableCount.tr(
            context: context,
            namedArgs: {'count': stock.toString()},
          );
    final status = multiple && qty > Decimal.zero && !out
        ? [stockLabel, PosKeys.inBasketCount.tr(
            context: context,
            namedArgs: {'count': qty.toString()},
          )].join(' · ')
        : stockLabel;
    final favorite = AppIconButton(
      widget.favorite ? AppIcons.star : AppIcons.starOutline,
      tooltipKey: PosKeys.favorites,
      onPressed: widget.interactive ? widget.onFavorite : null,
      size: AppButtonSize.small,
      color: widget.favorite ? scheme.primary : scheme.onSurfaceVariant,
    );
    return AppProductCard(
      uniform: true,
      quickAction: true,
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
      media: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: scheme.surfaceContainerLow,
            child: image != null && image.isNotEmpty
                ? AppImage.network(image, semanticsLabel: title, fit: BoxFit.contain)
                : const Center(child: AppIcon(AppIcons.image, size: AppIconSize.lg)),
          ),
          PositionedDirectional(
            top: context.ui.spacing.xs,
            end: context.ui.spacing.xs,
            child: Material(
              shape: const CircleBorder(),
              color: scheme.surface,
              child: favorite,
            ),
          ),
        ],
      ),
      accessory: widget.view == PosCatalogView.images ? null : favorite,
      price: price == null
          ? const AppText(PosKeys.noPrice, type: AppTextType.bodySmall)
          : posMoney(c, Money(price, c.basket!.currency)),
      status: Tooltip(
        message: status,
        child: AppText.raw(
          status,
          type: AppTextType.bodySmall,
          color: out ? scheme.error : scheme.onSurfaceVariant,
          maxLines: 2,
          useEllipsis: true,
        ),
      ),
      options: pending
          ? Center(
              child: failed
                  ? AppButton(PosKeys.retry, onPressed: !widget.interactive ? null : () {
                      setState(() => failed = false);
                      _load();
                    })
                  : const AppLoadingIndicator(),
            )
          : multiple
          ? AbsorbPointer(
              absorbing: adding || !widget.interactive,
              child: PosTileChoices(
                rows: rows,
                active: active!,
                swatches: swatches,
                onSelect: _select,
              ),
            )
          : _single(context, qty),
      action: Row(
        children: [
          Expanded(
            child: AppButton(
              ambiguous ? PosKeys.select : out && branches
                  ? PosKeys.otherBranches
                  : !enough && !pending ? PosKeys.lowStock : PosKeys.addItem,
              icon: out && branches ? AppIcons.warehouses : AppIcons.add,
              isLoading: adding,
              expand: true,
              variant: out ? AppButtonVariant.outlined : AppButtonVariant.secondary,
              onPressed: enabled ? add : widget.interactive && out && branches && id != null ? lookup : null,
            ),
          ),
          if (!out && branches && id != null)
            AppIconButton(
              AppIcons.warehouses,
              tooltipKey: PosKeys.otherBranches,
              onPressed: widget.interactive ? lookup : null,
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
