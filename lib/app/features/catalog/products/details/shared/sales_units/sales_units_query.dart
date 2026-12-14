import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';

enum SalesUnitsTab { summary, variants, price, barcode, quantity }

enum SalesUnitsStatusFilter { all, active, inactive }

enum SalesUnitsVariantRecordFilter { all, draft, saved }

enum SalesUnitsPriceIssueFilter {
  all,
  missingPrice,
  belowCost,
  missingCost,
  noRate,
}

enum SalesUnitsPriceSourceFilter { all, manual, rule }

enum SalesUnitsBarcodePresenceFilter { all, missingOnly }

enum SalesUnitsBarcodeSourceFilter { all, factory, internal }

enum SalesUnitsQuantityFilter { all, outOfStock, inStock }

/// View-state query for the unified Sales Units tabs.
class SalesUnitsQuery extends Equatable {
  const SalesUnitsQuery({
    this.search = '',
    this.colorKey,
    this.colorName,
    this.sizeId,
    this.sizeName,
    this.status = SalesUnitsStatusFilter.all,
    this.variantRecord = SalesUnitsVariantRecordFilter.all,
    this.brokenReferenceOnly = false,
    this.priceListId,
    this.priceSource = SalesUnitsPriceSourceFilter.all,
    this.priceIssue = SalesUnitsPriceIssueFilter.all,
    this.barcodePresence = SalesUnitsBarcodePresenceFilter.all,
    this.barcodeSource = SalesUnitsBarcodeSourceFilter.all,
    this.barcodeType,
    this.quantity = SalesUnitsQuantityFilter.all,
    this.sorts = const [],
  });

  final String search;
  final String? colorKey;
  final String? colorName;
  final int? sizeId;
  final String? sizeName;
  final SalesUnitsStatusFilter status;

  final SalesUnitsVariantRecordFilter variantRecord;
  final bool brokenReferenceOnly;

  final int? priceListId;
  final SalesUnitsPriceSourceFilter priceSource;
  final SalesUnitsPriceIssueFilter priceIssue;

  final SalesUnitsBarcodePresenceFilter barcodePresence;
  final SalesUnitsBarcodeSourceFilter barcodeSource;
  final String? barcodeType;

  final SalesUnitsQuantityFilter quantity;

  final List<FilterBarSort> sorts;

  bool get hasCommonFilters =>
      search.trim().isNotEmpty ||
      colorKey != null ||
      sizeId != null ||
      status != SalesUnitsStatusFilter.all;

  SalesUnitsQuery copyWith({
    String? search,
    String? colorKey,
    String? colorName,
    bool clearColor = false,
    int? sizeId,
    String? sizeName,
    bool clearSize = false,
    SalesUnitsStatusFilter? status,
    SalesUnitsVariantRecordFilter? variantRecord,
    bool? brokenReferenceOnly,
    int? priceListId,
    bool clearPriceList = false,
    SalesUnitsPriceSourceFilter? priceSource,
    SalesUnitsPriceIssueFilter? priceIssue,
    SalesUnitsBarcodePresenceFilter? barcodePresence,
    SalesUnitsBarcodeSourceFilter? barcodeSource,
    String? barcodeType,
    bool clearBarcodeType = false,
    SalesUnitsQuantityFilter? quantity,
    List<FilterBarSort>? sorts,
  }) => SalesUnitsQuery(
    search: search ?? this.search,
    colorKey: clearColor ? null : colorKey ?? this.colorKey,
    colorName: clearColor ? null : colorName ?? this.colorName,
    sizeId: clearSize ? null : sizeId ?? this.sizeId,
    sizeName: clearSize ? null : sizeName ?? this.sizeName,
    status: status ?? this.status,
    variantRecord: variantRecord ?? this.variantRecord,
    brokenReferenceOnly: brokenReferenceOnly ?? this.brokenReferenceOnly,
    priceListId: clearPriceList ? null : priceListId ?? this.priceListId,
    priceSource: priceSource ?? this.priceSource,
    priceIssue: priceIssue ?? this.priceIssue,
    barcodePresence: barcodePresence ?? this.barcodePresence,
    barcodeSource: barcodeSource ?? this.barcodeSource,
    barcodeType: clearBarcodeType ? null : barcodeType ?? this.barcodeType,
    quantity: quantity ?? this.quantity,
    sorts: sorts ?? this.sorts,
  );

  SalesUnitsQuery clearAll() => const SalesUnitsQuery();

  @override
  List<Object?> get props => [
    search,
    colorKey,
    colorName,
    sizeId,
    sizeName,
    status,
    variantRecord,
    brokenReferenceOnly,
    priceListId,
    priceSource,
    priceIssue,
    barcodePresence,
    barcodeSource,
    barcodeType,
    quantity,
    sorts,
  ];
}

abstract final class SalesUnitsSortKeys {
  static const color = 'color';
  static const size = 'size';
  static const sku = 'sku';
  static const status = 'status';

  static const draftsFirst = 'draftsFirst';
  static const price = 'price';
  static const margin = 'margin';
  static const cost = 'cost';
  static const missingFirst = 'missingFirst';
  static const lowestFirst = 'lowestFirst';

  static const Set<String> common = {color, size, sku, status};

  static Set<String> allowedFor(
    SalesUnitsTab tab, {
    required bool canViewCosts,
  }) => switch (tab) {
    SalesUnitsTab.summary => const {},
    SalesUnitsTab.variants => {...common, draftsFirst},
    SalesUnitsTab.price => {
      ...common,
      price,
      if (canViewCosts) ...{margin, cost},
    },
    SalesUnitsTab.barcode => {...common, missingFirst},
    SalesUnitsTab.quantity => {...common, lowestFirst},
  };
}

class SalesUnitsViewState extends Equatable {
  const SalesUnitsViewState({
    this.activeTab = SalesUnitsTab.variants,
    this.query = const SalesUnitsQuery(),
    this.selectedRowKeys = const {},
    this.showFilters = false,
    this.showSort = false,
    this.selectionMode = false,
    this.viewMode,
    this.activeVariantKey,
  });

  final SalesUnitsTab activeTab;
  final SalesUnitsQuery query;
  final Set<String> selectedRowKeys;
  final bool showFilters;
  final bool showSort;
  final bool selectionMode;
  final AppViewMode? viewMode;
  final String? activeVariantKey;

  SalesUnitsViewState copyWith({
    SalesUnitsTab? activeTab,
    SalesUnitsQuery? query,
    Set<String>? selectedRowKeys,
    bool? showFilters,
    bool? showSort,
    bool? selectionMode,
    AppViewMode? viewMode,
    bool clearViewMode = false,
    String? activeVariantKey,
    bool clearActiveVariant = false,
  }) => SalesUnitsViewState(
    activeTab: activeTab ?? this.activeTab,
    query: query ?? this.query,
    selectedRowKeys: selectedRowKeys ?? this.selectedRowKeys,
    showFilters: showFilters ?? this.showFilters,
    showSort: showSort ?? this.showSort,
    selectionMode: selectionMode ?? this.selectionMode,
    viewMode: clearViewMode ? null : viewMode ?? this.viewMode,
    activeVariantKey: clearActiveVariant
        ? null
        : activeVariantKey ?? this.activeVariantKey,
  );

  @override
  List<Object?> get props => [
    activeTab,
    query,
    selectedRowKeys,
    showFilters,
    showSort,
    selectionMode,
    viewMode,
    activeVariantKey,
  ];
}
