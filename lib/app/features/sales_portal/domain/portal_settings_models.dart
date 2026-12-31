enum PortalStockDisplay { exact, level, hidden }

final class PortalSettingsValues {
  const PortalSettingsValues({
    required this.stockDisplay,
    required this.lowStockThreshold,
    required this.otherBranches,
    required this.showUnavailable,
    required this.customerModePrice,
    required this.customerModeStock,
    required this.orderExpiryHours,
  });
  final PortalStockDisplay stockDisplay, customerModeStock;
  final int lowStockThreshold, orderExpiryHours;
  final bool otherBranches, showUnavailable, customerModePrice;
}

final class PortalSettings {
  const PortalSettings({
    required this.branchId,
    required this.values,
    required this.canEdit,
    this.updatedAt,
  });
  final int branchId;
  final PortalSettingsValues values;
  final bool canEdit;

  /// Server version token; pass back exactly as received.
  final String? updatedAt;
}

extension PortalPolicyFields on PortalSettingsValues {
  bool get valid =>
      lowStockThreshold >= 0 &&
      lowStockThreshold <= 1000 &&
      orderExpiryHours >= 1 &&
      orderExpiryHours <= 168 &&
      customerModeStock != PortalStockDisplay.exact;

  Map<String, Object> changesFrom(PortalSettingsValues? original) => {
    if (stockDisplay != original?.stockDisplay)
      'stock_display': stockDisplay.name,
    if (lowStockThreshold != original?.lowStockThreshold)
      'low_stock_threshold': lowStockThreshold,
    if (otherBranches != original?.otherBranches)
      'other_branches': otherBranches,
    if (showUnavailable != original?.showUnavailable)
      'show_unavailable': showUnavailable,
    if (customerModePrice != original?.customerModePrice)
      'customer_mode_price': customerModePrice,
    if (customerModeStock != original?.customerModeStock)
      'customer_mode_stock': customerModeStock.name,
    if (orderExpiryHours != original?.orderExpiryHours)
      'order_expiry_hours': orderExpiryHours,
  };
}
