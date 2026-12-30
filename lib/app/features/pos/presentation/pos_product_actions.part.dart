part of 'pos_catalog_product_tile.dart';

extension _ProductActions on _ProductTileState {
  (int?, String?, int?, int?, int) get _scope => (
    c.session, c.basket?.uuid, c.basket?.listId, c.basket?.currency, product,
  );

  bool _enough(PosProductVariant row) {
    final used = c.basket!.lines.where((l) => l.variant.id == row.variantId);
    return c.editable && row.price != null &&
        row.available >= (used.firstOrNull?.quantity ?? Decimal.zero) + Decimal.one;
  }

  void _toggle() {
    if (!widget.interactive || adding) return;
    update(() {
      expanded = !expanded;
      disambiguate = null;
    });
    if (expanded && rows.isEmpty) _load();
  }

  Future<void> _load() async {
    if (loading) return;
    final revision = _interactionRevision;
    final scope = _scope;
    bool valid() => mounted && scope == _scope &&
        revision == _interactionRevision && widget.interactive;
    update(() {
      loading = true;
      failed = false;
    });
    try {
      final result = await loadPosOptions(c, product);
      if (!valid()) return;
      if (result.isEmpty) {
        update(() => failed = true);
        return;
      }
      rows = result;
      final match = widget.item.matchedVariantId ?? widget.item.singleVariantId;
      _select(rows.where((r) => r.variantId == match).firstOrNull ??
          PosTileChoices.initial(rows));
      if (rows.any((r) => r.color != null && r.swatchHex == null)) {
        final colors = await c.repo.catalogSwatchColors(product)
            .onError((_, _) => const <int, String>{});
        if (valid()) update(() => swatches = colors);
      }
    } catch (_) {
      if (valid()) update(() => failed = true);
    } finally {
      if (valid()) update(() => loading = false);
    }
  }

  void _select(PosProductVariant row) {
    if (adding) return;
    update(() {
      active = row;
      disambiguate = null;
    });
    _checkBranch(row.variantId, row.available);
  }

  void _choose(PosProductVariant row) {
    if (!widget.interactive || adding || !c.editable) return;
    _select(row);
    final matches = rows.where(
      (r) => r.color == row.color && r.size == row.size,
    ).toList();
    if (matches.length > 1) {
      update(() => disambiguate = matches);
    } else if (_enough(row)) {
      _resolve(row.variantId);
    }
  }

  Future<void> _resolve(int id) async {
    if (adding || !c.editable || !widget.interactive) return;
    final scope = _scope;
    final revision = _interactionRevision;
    bool current() => mounted && widget.interactive && !c.isClosed &&
        scope == _scope && revision == _interactionRevision && c.editable;
    update(() => adding = true);
    try {
      await c.scans.add(() async {
        if (!current()) return;
        final chosen = await choosePosCatalogVariant(
          context, c, productId: product, title: widget.item.name,
          preferredVariantId: id,
        );
        if (!current() || chosen == null || chosen.id != id) return;
        if (await c.add(chosen) && current()) {
          update(() => disambiguate = null);
          widget.onAdded();
        }
      });
    } catch (e) {
      if (current()) c.report(e);
    } finally {
      update(() => adding = false);
    }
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
      update(() {
        elsewhere[id] = stock.any(
          (r) => posDecimal(r['quantity_available']).sign > 0,
        );
      });
    } catch (_) {
      // Unknown is different from zero. The lookup button supports retry.
    }
  }

}
