part of 'pos_catalog.dart';

extension _CatalogLoad on _PosCatalogState {
  Future<void> _categories() async {
    try {
      final rows = await c.repo.catalogCategories(c.shift!.terminalId);
      if (mounted)
        _update(() {
          categories = rows;
          categoryFailed = false;
        });
    } catch (e) {
      if (mounted) {
        c.report(e);
        _update(() => categoryFailed = true);
      }
    }
  }

  Future<void> _load({bool more = false}) async {
    debounce?.cancel();
    final revision = ++_revision;
    final terminal = c.shift!.terminalId;
    final basket = c.basket!;
    final wanted = favoritesOnly ? Set.of(prefs.favorites) : null;
    final size = wanted == null ? _PosCatalogState._pageSize : 100;
    var offset = more ? _offset : 0;
    _update(() {
      busy = true;
      stale = !more;
      failed = limited = false;
      if (!more) hasMore = false;
    });
    try {
      final result = <int, PosCatalogProduct>{
        if (more)
          for (final p in products) p.productId: p,
      };
      var next = false;
      // The server caps offsets at 10,000. Never re-request a clamped page.
      while (wanted == null || wanted.isNotEmpty) {
        final rows = await c.repo.catalogProducts(
          terminal,
          basket.listId,
          basket.currency,
          query: search.text.trim(),
          category: category,
          onlyAvailable: available,
          sort: prefs.bestSelling
              ? PosCatalogSort.bestSelling
              : PosCatalogSort.name,
          limit: size,
          offset: offset,
        );
        if (!mounted || revision != _revision || !c.inScope) return;
        for (final row in rows) {
          if (wanted == null || wanted.remove(row.productId))
            result[row.productId] = row;
        }
        offset += rows.length;
        next = rows.length == size && (wanted == null || wanted.isNotEmpty);
        if (!next || wanted == null || offset > 10000) break;
        // Only matching cards are retained. The next request is cancellable
        // by any filter change through the revision check above.
        if (result.isNotEmpty)
          _update(() {
            products = result.values.toList();
            stale = false;
          });
      }
      _update(() {
        _offset = offset;
        products = result.values.toList();
        if (!more) generation++;
        stale = false;
        limited = next && offset > 10000;
        hasMore = next && !limited;
      });
    } catch (e) {
      if (mounted && revision == _revision) {
        c.report(e);
        _update(() {
          failed = true;
          if (!more) products = [];
          stale = false;
        });
      }
    } finally {
      if (mounted && revision == _revision) _update(() => busy = false);
    }
  }
}
