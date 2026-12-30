import 'package:flutter/material.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'pos_product_surface.dart';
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

part 'pos_product_actions.part.dart';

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

  bool expanded = false;
  bool loading = false;
  List<PosProductVariant>? disambiguate;

  @override
  void initState() {
    super.initState();
    if (!multiple) _checkBranch(widget.item.singleVariantId!, widget.item.available);
  }

  @override
  void didUpdateWidget(covariant PosCatalogProductTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.interactive && !widget.interactive) {
      _interactionRevision++;
      loading = false;
      rows = [];
      disambiguate = null;
      active = null;
      elsewhere.clear();
    }
    if (!oldWidget.interactive && widget.interactive) {
      if (expanded) _load();
      if (!multiple) _checkBranch(widget.item.singleVariantId!, widget.item.available);
    }
  }

  void update(VoidCallback change) {
    if (mounted) setState(change);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final title = item.name;
    final image = active?.image ?? item.image;
    final pending = expanded && active == null;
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
    void add() {
      if (active == null) {
        _resolve(item.singleVariantId!);
      } else {
        _choose(active!);
      }
    }
    void lookup() => showBranchStock(context, c, id!, title, choices: rows);

    final stockLabel = out
        ? (remote ? PosKeys.elsewhere : PosKeys.soldOutHere).tr(context: context)
        : PosKeys.availableCount.tr(
            context: context,
            namedArgs: {'count': stock.toString()},
          );
    final status = rows.isNotEmpty && qty > Decimal.zero && !out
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
    return PosProductSurface(
      strip: widget.view == PosCatalogView.list,
      expanded: expanded,
      onTap: widget.interactive && !adding ? _toggle : null,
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
      options: _details(context),
      action: _action(
        context,
        id: id,
        enabled: enabled,
        out: out,
        enough: enough,
        pending: pending,
        ambiguous: ambiguous,
        add: add,
        lookup: lookup,
      ),
    );
  }

  Widget _details(BuildContext context) {
    if (failed) {
      return AppButton(PosKeys.retry, onPressed: widget.interactive ? _load : null);
    }
    if (active == null) return const Center(child: AppLoadingIndicator());
    final matches = disambiguate;
    return AbsorbPointer(
      absorbing: adding || !widget.interactive,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PosTileChoices(
            rows: rows,
            active: active!,
            swatches: swatches,
            onSelect: _select,
            onSize: _choose,
            canAdd: _enough,
          ),
          if (matches != null)
            PosVariantPicker(
              key: ValueKey((active!.color, active!.size)),
              title: widget.item.name,
              controller: c,
              rows: matches,
              onPick: _resolve,
            ),
          if (active!.barcode case final code?)
            AppText.raw(code, type: AppTextType.bodySmall),
        ],
      ),
    );
  }

  Widget _action(
    BuildContext context, {
    required int? id,
    required bool enabled,
    required bool out,
    required bool enough,
    required bool pending,
    required bool ambiguous,
    required VoidCallback add,
    required VoidCallback lookup,
  }) {
    if (!expanded && multiple) {
      return AppButton(
        PosKeys.select,
        icon: AppIcons.expand,
        variant: AppButtonVariant.outlined,
        size: AppButtonSize.small,
        onPressed: widget.interactive ? _toggle : null,
      );
    }
    final stockAction = widget.interactive && branches && id != null && !adding
        ? lookup
        : null;
    final direct = !expanded && !out && enough && !adding;
    return Row(
      children: [
        if (direct)
          AppIconButton(
            AppIcons.add,
            key: ValueKey('pos.plus.$product'),
            tooltipKey: PosKeys.addItem,
            variant: AppButtonVariant.primary,
            onPressed: enabled ? add : null,
          )
        else
          Expanded(
            child: AppButton(
              ambiguous ? PosKeys.select : out && branches
                  ? PosKeys.otherBranches
                  : !enough && !pending ? PosKeys.lowStock : PosKeys.addItem,
              icon: out && branches ? AppIcons.warehouses : AppIcons.add,
              isLoading: adding,
              expand: true,
              variant: out ? AppButtonVariant.outlined : AppButtonVariant.secondary,
              onPressed: enabled ? add : out ? stockAction : null,
            ),
          ),
        if (!out && stockAction != null)
          AppIconButton(
            AppIcons.warehouses,
            tooltipKey: PosKeys.otherBranches,
            onPressed: stockAction,
            size: AppButtonSize.small,
          ),
      ],
    );
  }
}
