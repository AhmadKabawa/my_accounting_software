import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';

import '../domain/portal_settings_models.dart';
import '../domain/portal_settings_repository.dart';
import 'portal_rpc.dart';

final class PortalSettingsRepositoryImpl implements PortalSettingsRepository {
  const PortalSettingsRepositoryImpl(this.rpc);
  final PortalRpc rpc;

  @override
  Future<Either<Failure, PortalSettings>> settings(int branchId) =>
      rpc('portal_settings_get', {'p_branch': branchId}, decode);

  @override
  Future<Either<Failure, PortalSettings>> save(
    int branchId,
    PortalSettingsValues values, {
    String? expectedUpdatedAt,
  }) => rpc('portal_settings_save', {
    'p_branch': branchId,
    'p_expected_updated_at': expectedUpdatedAt,
    'p_values': {
      'stock_display': values.stockDisplay.name,
      'low_stock_threshold': values.lowStockThreshold,
      'other_branches': values.otherBranches,
      'show_unavailable': values.showUnavailable,
      'customer_mode_price': values.customerModePrice,
      'customer_mode_stock': values.customerModeStock.name,
      'order_expiry_hours': values.orderExpiryHours,
    },
  }, decode);

  static PortalSettings decode(PortalJson j) {
    final v = j['values'] as PortalJson;
    return PortalSettings(
      branchId: portalInt(j['branch_id']),
      canEdit: j['can_edit'],
      updatedAt: j['updated_at'],
      values: PortalSettingsValues(
        stockDisplay: PortalStockDisplay.values.byName(v['stock_display']),
        lowStockThreshold: portalInt(v['low_stock_threshold']),
        otherBranches: v['other_branches'],
        showUnavailable: v['show_unavailable'],
        customerModePrice: v['customer_mode_price'],
        customerModeStock: PortalStockDisplay.values.byName(
          v['customer_mode_stock'],
        ),
        orderExpiryHours: portalInt(v['order_expiry_hours']),
      ),
    );
  }
}
