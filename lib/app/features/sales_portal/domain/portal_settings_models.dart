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
