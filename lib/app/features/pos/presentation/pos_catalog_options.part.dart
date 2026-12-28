part of 'pos_catalog_product_tile.dart';

extension _ProductOptions on _ProductTileState {
  Future<void> _load() async {
    try {
      final result = await loadPosOptions(c, product);
      if (!mounted) return;
      if (result.isEmpty) {
        _update(() => failed = true);
        return;
      }
      rows = result;
      final match = widget.item.matchedVariantId;
      _select(
        rows.where((r) => r.variantId == match).firstOrNull ??
            PosTileChoices.initial(rows),
      );
      if (rows.any((r) => r.color != null && r.swatchHex == null)) {
        final colors = await c.repo
            .catalogSwatchColors(product)
            .onError((_, _) => const <int, String>{});
        if (mounted) _update(() => swatches = colors);
      }
    } catch (_) {
      if (mounted) _update(() => failed = true);
    }
  }

  void _select(PosProductVariant row) {
    _update(() => active = row);
    _checkBranch(row.variantId, row.available);
  }

  Future<void> _checkBranch(int id, Decimal available) async {
    if (!branches || elsewhere.containsKey(id) || available.sign > 0) return;
    final branch = c.access.state.selectedBranchId;
    try {
      final stock = await c.repo.rows('branch_stock_lookup', {
        'p_variant': id,
        'p_current_branch': branch,
      });
      if (!mounted || !branches || c.access.state.selectedBranchId != branch)
        return;
      _update(() {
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
    _update(() => adding = true);
    try {
      await c.scans.add(() async {
        if (!mounted || !c.editable) return;
        final chosen = await choosePosCatalogVariant(
          context,
          c,
          productId: product,
          title: widget.item.name,
          preferredVariantId: ambiguous
              ? null
              : active?.variantId ?? widget.item.singleVariantId,
        );
        if (mounted && chosen != null && await c.add(chosen) && mounted) {
          widget.onAdded();
        }
      });
    } catch (e) {
      c.report(e);
    } finally {
      if (mounted) _update(() => adding = false);
    }
  }
}
