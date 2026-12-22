import 'sales_units_actions.dart';
import 'package:flutter/foundation.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';

/// Holds UI view state only for the Sales Units section (no data copies, no save logic).
class SalesUnitsViewController extends ChangeNotifier {
  SalesUnitsViewController({SalesUnitsTab initialTab = SalesUnitsTab.variants})
    : _state = SalesUnitsViewState(
        activeTab: initialTab,
        query: SalesUnitsQuery(sorts: _defaultSortsFor(initialTab)),
      );

  static List<FilterBarSort> _defaultSortsFor(SalesUnitsTab tab) =>
      switch (tab) {
        SalesUnitsTab.variants => const [
          FilterBarSort(SalesUnitsSortKeys.draftsFirst, true),
        ],
        SalesUnitsTab.barcode => const [
          FilterBarSort(SalesUnitsSortKeys.missingFirst, true),
        ],
        SalesUnitsTab.quantity => const [
          FilterBarSort(SalesUnitsSortKeys.lowestFirst, true),
        ],
        _ => const [],
      };

  SalesUnitsViewState _state;
  final _queries = <SalesUnitsTab, SalesUnitsQuery>{};

  SalesUnitsQuery queryFor(SalesUnitsTab tab) => tab == _state.activeTab
      ? _state.query
      : _queries[tab] ?? SalesUnitsQuery(sorts: _defaultSortsFor(tab));

  Iterable<SalesUnitsTab> get inactiveFilterTabs => SalesUnitsTab.values.where(
    (tab) =>
        tab != _state.activeTab &&
        queryFor(tab).copyWith(sorts: const []) != const SalesUnitsQuery(),
  );

  void clearInactiveFilters(SalesUnitsTab tab) {
    if (_disposed || tab == _state.activeTab) return;
    _queries[tab] = SalesUnitsQuery(sorts: queryFor(tab).sorts);
    notifyListeners();
  }

  late final _query = ValueNotifier(_state.query);
  ValueListenable<SalesUnitsQuery> get queryListenable => _query;
  bool _disposed = false;
  SalesUnitsViewState get state => _state;
  SalesUnitsAction? panelAction;

  void syncFromTab(SalesUnitsTab nextTab, {required bool canViewCosts}) {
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
    final nextQuery = queryFor(tab);
    final preservedSorts = nextQuery.sorts
        .where((sort) => allowed.contains(sort.key))
        .toList(growable: false);
    _update(
      _state.copyWith(
        activeTab: tab,
        query: nextQuery.copyWith(
          sorts: preservedSorts.isEmpty
              ? _defaultSortsFor(tab)
              : preservedSorts,
        ),
      ),
    );
  }

  String? _scannedRow;
  String? get scannedRow => _scannedRow;

  void setSearch(String value) {
    final hadScannedRow = _scannedRow != null;
    _scannedRow = null;
    final query = _state.query.copyWith(search: value);
    if (hadScannedRow && query == _state.query && !_disposed) {
      notifyListeners();
    } else {
      _update(_state.copyWith(query: query));
    }
  }

  void showScannedBarcode(String barcode, String rowKey) {
    if (_disposed) return;
    _scannedRow = rowKey;
    final query = _state.query.copyWith(
      search: barcode,
      clearColor: true,
      clearSize: true,
      status: SalesUnitsStatusFilter.all,
      variantRecord: SalesUnitsVariantRecordFilter.all,
      brokenReferenceOnly: false,
      barcodePresence: SalesUnitsBarcodePresenceFilter.all,
      barcodeSource: SalesUnitsBarcodeSourceFilter.all,
      clearBarcodeType: true,
    );
    if (query == _state.query) {
      notifyListeners();
    } else {
      _update(_state.copyWith(query: query));
    }
  }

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

  void setPriceListFilter(Set<int> priceListIds) => _update(
    _state.copyWith(
      query: _state.query.copyWith(
        priceListIds: Set<int>.unmodifiable(priceListIds),
      ),
    ),
  );

  void setPriceSourceFilter(SalesUnitsPriceSourceFilter value) => _update(
    _state.copyWith(query: _state.query.copyWith(priceSource: value)),
  );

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

  void clearFilters() => _update(
    _state.copyWith(query: SalesUnitsQuery(sorts: _state.query.sorts)),
  );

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

  void setSelectedRowKeys(Set<String> keys) =>
      _update(_state.copyWith(selectedRowKeys: Set<String>.unmodifiable(keys)));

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
        query: baseQuery.copyWith(
          sorts: filteredSorts.isEmpty ? _defaultSortsFor(tab) : filteredSorts,
        ),
        showFilters: true,
      ),
    );
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _query.dispose();
    super.dispose();
  }

  void _update(SalesUnitsViewState next) {
    if (_disposed || next == _state) return;
    _queries[_state.activeTab] = _state.query;
    if (next.activeTab != _state.activeTab) _scannedRow = null;
    _state = next;
    _query.value = next.query;
    notifyListeners();
  }
}
