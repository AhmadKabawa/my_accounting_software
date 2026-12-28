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
  PosController get c => widget.controller;
  int get product => widget.item['product_id'] as int;
  bool get multiple => widget.item['single_variant_id'] == null;
  bool get branches => c.can('inventory.view_other_branches');
  List<PosJson> rows = [];
  Map<int, String> swatches = {};
  PosJson? active;
  bool adding = false, failed = false;
  final elsewhere = <int, bool>{};

  @override
  void initState() {
    super.initState();
    if (multiple) {
      _load();
    } else {
      _checkBranch(widget.item['single_variant_id'] as int, widget.item);
    }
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
      final match = widget.item['matched_variant_id'];
      _select(rows.where((r) => r['variant_id'] == match).firstOrNull ??
          PosTileChoices.initial(rows));
      if (rows.any((r) => r['color'] != null)) {
        final colors = await posSwatches(c, product);
        if (mounted) setState(() => swatches = colors);
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  void _select(PosJson row) {
    setState(() => active = row);
    _checkBranch(row['variant_id'] as int, row);
  }

  Future<void> _checkBranch(int id, PosJson row) async {
    if (!branches || elsewhere.containsKey(id) ||
        posDecimal(row['available']).sign > 0) return;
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
    if (adding || !c.editable) return;
    setState(() => adding = true);
    try {
      final chosen = await choosePosCatalogVariant(context, c, {
        ...widget.item,
        if (!ambiguous && active != null)
          'single_variant_id': active!['variant_id'],
      });
      if (mounted && chosen != null && await c.add(chosen) && mounted) {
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
    final title = item['name'].toString();
    final image = item['image'];
    final pending = multiple && active == null;
    final price = active == null ? item['price_min'] : active!['price'];
    final id = (active?['variant_id'] ?? item['single_variant_id']) as int?;
    final stock = posDecimal((active ?? item)['available']);
    final line = c.basket!.lines.where((l) => l.variant.id == id).firstOrNull;
    final qty = line?.quantity ?? Decimal.zero;
    final out = stock.sign <= 0;
    final remote = branches && elsewhere[id] == true;
    final enough = stock >= qty + Decimal.one;
    final ambiguous = active != null && rows.where(
      (r) => r['color'] == active!['color'] && r['size'] == active!['size'],
    ).length > 1;
    final enabled = !pending && !adding && c.editable &&
        (ambiguous || (price != null && enough));
    final scheme = Theme.of(context).colorScheme;
    void add() => _resolve(ambiguous: ambiguous);
    void lookup() => showBranchStock(context, c, id!, [
      title,
      active?['color'],
      active?['size'],
    ].whereType<String>().join(' · '));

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
    return AppProductCard(
      uniform: true,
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
        child: image is String && image.isNotEmpty
            ? AppImage.network(image, semanticsLabel: title, fit: BoxFit.contain)
            : const Center(child: AppIcon(AppIcons.image, size: AppIconSize.lg)),
      ),
      accessory: AppIconButton(
        widget.favorite ? AppIcons.star : AppIcons.starOutline,
        tooltipKey: PosKeys.favorites,
        onPressed: widget.onFavorite,
        size: AppButtonSize.small,
      ),
      price: price == null
          ? const AppText(PosKeys.noPrice, type: AppTextType.bodySmall)
          : posMoney(c, Money.fromRaw(price, c.basket!.currency)),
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
                  ? AppButton(PosKeys.retry, onPressed: () {
                      setState(() => failed = false);
                      _load();
                    })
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
                onAmbiguous: () => _resolve(ambiguous: true),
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
              variant: out ? AppButtonVariant.outlined : AppButtonVariant.primary,
              onPressed: enabled ? add : out && branches && id != null ? lookup : null,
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
