import 'package:flutter/foundation.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/state/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

/// Holds UI view state only for the Sales Units section (no data copies, no save logic).
class SalesUnitsViewController extends ChangeNotifier {
  SalesUnitsViewController({
    SalesUnitsTab initialTab = SalesUnitsTab.variants,
  }) : _state = SalesUnitsViewState(activeTab: initialTab);

  SalesUnitsViewState _state;
  SalesUnitsViewState get state => _state;

  static SalesUnitsTab tabFromLocation(ProductDetailsLocation location) {
    if (location.tab == ProductDetailsTab.pricing) {
      return SalesUnitsTab.price;
    }
    if (location.tab == ProductDetailsTab.details &&
        location.section == ProductDetailsSection.barcodes) {
      return SalesUnitsTab.barcode;
    }
    return switch (location.subTab) {
      'summary' => SalesUnitsTab.summary,
      'price' => SalesUnitsTab.price,
      'barcode' => SalesUnitsTab.barcode,
      'quantity' => SalesUnitsTab.quantity,
      _ => SalesUnitsTab.variants,
    };
  }

  static ProductDetailsLocation locationForTab(SalesUnitsTab tab) =>
      switch (tab) {
        SalesUnitsTab.summary => const ProductDetailsLocation(
          tab: ProductDetailsTab.variants,
          subTab: 'summary',
        ),
        SalesUnitsTab.variants => const ProductDetailsLocation(
          tab: ProductDetailsTab.variants,
        ),
        SalesUnitsTab.price => const ProductDetailsLocation(
          tab: ProductDetailsTab.pricing,
        ),
        SalesUnitsTab.barcode => const ProductDetailsLocation(
          tab: ProductDetailsTab.details,
          section: ProductDetailsSection.barcodes,
        ),
        SalesUnitsTab.quantity => const ProductDetailsLocation(
          tab: ProductDetailsTab.variants,
          subTab: 'quantity',
        ),
      };

  void syncFromLocation(
    ProductDetailsLocation location, {
    required bool canViewCosts,
  }) {
    final nextTab = tabFromLocation(location);
    if (nextTab == _state.activeTab) return;
    _setTabInternal(nextTab, canViewCosts: canViewCosts);
  }

  void setTab(SalesUnitsTab tab, {required bool canViewCosts}) {
    if (tab == _state.activeTab) return;
    _setTabInternal(tab, canViewCosts: canViewCosts);
  }

  void _setTabInternal(SalesUnitsTab tab, {required bool canViewCosts}) {
    final allowed = SalesUnitsSortKeys.allowedFor(
      tab,
      canViewCosts: canViewCosts,
    );
    final preservedSorts = _state.query.sorts
        .where((sort) => allowed.contains(sort.key))
        .toList(growable: false);
    _update(
      _state.copyWith(
        activeTab: tab,
        query: _state.query.copyWith(sorts: preservedSorts),
      ),
    );
  }

  void setSearch(String value) =>
      _update(_state.copyWith(query: _state.query.copyWith(search: value)));

  void setColorFilter(String? colorKey) => _update(
    _state.copyWith(
      query: _state.query.copyWith(
        colorKey: colorKey,
        clearColor: colorKey == null,
      ),
    ),
  );

  void setSizeFilter(int? sizeId) => _update(
    _state.copyWith(
      query: _state.query.copyWith(sizeId: sizeId, clearSize: sizeId == null),
    ),
  );

  void setStatusFilter(SalesUnitsStatusFilter status) =>
      _update(_state.copyWith(query: _state.query.copyWith(status: status)));

  void setVariantRecordFilter(SalesUnitsVariantRecordFilter value) => _update(
    _state.copyWith(query: _state.query.copyWith(variantRecord: value)),
  );

  void setBrokenReferenceOnly(bool value) => _update(
    _state.copyWith(query: _state.query.copyWith(brokenReferenceOnly: value)),
  );

  void setPriceListFilter(int? priceListId) => _update(
    _state.copyWith(
      query: _state.query.copyWith(
        priceListId: priceListId,
        clearPriceList: priceListId == null,
      ),
    ),
  );

  void setPriceSourceFilter(SalesUnitsPriceSourceFilter value) =>
      _update(_state.copyWith(query: _state.query.copyWith(priceSource: value)));

  void setPriceIssueFilter(SalesUnitsPriceIssueFilter value) =>
      _update(_state.copyWith(query: _state.query.copyWith(priceIssue: value)));

  void setBarcodePresenceFilter(SalesUnitsBarcodePresenceFilter value) =>
      _update(
        _state.copyWith(query: _state.query.copyWith(barcodePresence: value)),
      );

  void setBarcodeSourceFilter(SalesUnitsBarcodeSourceFilter value) => _update(
    _state.copyWith(query: _state.query.copyWith(barcodeSource: value)),
  );

  void setBarcodeTypeFilter(String? type) => _update(
    _state.copyWith(
      query: _state.query.copyWith(
        barcodeType: type,
        clearBarcodeType: type == null,
      ),
    ),
  );

  void setQuantityFilter(SalesUnitsQuantityFilter value) =>
      _update(_state.copyWith(query: _state.query.copyWith(quantity: value)));

  void setSorts(List<FilterBarSort> sorts) =>
      _update(_state.copyWith(query: _state.query.copyWith(sorts: sorts)));

  void clearFilters() => _update(_state.copyWith(query: _state.query.clearAll()));

  void toggleFilters() =>
      _update(_state.copyWith(showFilters: !_state.showFilters));

  void toggleSort() => _update(_state.copyWith(showSort: !_state.showSort));

  void toggleSelectionMode() {
    final next = !_state.selectionMode;
    _update(
      _state.copyWith(
        selectionMode: next,
        selectedRowKeys: next ? _state.selectedRowKeys : const {},
      ),
    );
  }

  void setSelectedRowKeys(Set<String> keys) => _update(
    _state.copyWith(selectedRowKeys: Set<String>.unmodifiable(keys)),
  );

  void clearSelection() =>
      _update(_state.copyWith(selectedRowKeys: const {}, selectionMode: false));

  void setViewMode(AppViewMode mode) =>
      _update(_state.copyWith(viewMode: mode));

  void openVariantDetails(String rowKey) =>
      _update(_state.copyWith(activeVariantKey: rowKey));

  void closeVariantDetails() =>
      _update(_state.copyWith(clearActiveVariant: true));

  void openFromSummary(
    SalesUnitsTab tab, {
    required bool canViewCosts,
    SalesUnitsQuery Function(SalesUnitsQuery current)? updateQuery,
  }) {
    final allowed = SalesUnitsSortKeys.allowedFor(
      tab,
      canViewCosts: canViewCosts,
    );
    final baseQuery = updateQuery != null
        ? updateQuery(const SalesUnitsQuery())
        : const SalesUnitsQuery();
    final filteredSorts = baseQuery.sorts
        .where((sort) => allowed.contains(sort.key))
        .toList(growable: false);
    _update(
      _state.copyWith(
        activeTab: tab,
        query: baseQuery.copyWith(sorts: filteredSorts),
        showFilters: true,
      ),
    );
  }

  void _update(SalesUnitsViewState next) {
    if (next == _state) return;
    _state = next;
    notifyListeners();
  }
}
