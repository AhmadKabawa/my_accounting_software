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
    PortalSettingsValues? original,
  }) => rpc('portal_settings_save', {
    'p_branch': branchId,
    'p_expected_updated_at': expectedUpdatedAt,
    'p_values': values.changesFrom(original),
  }, decode);

  static PortalSettings decode(PortalJson j) {
    final v = j['values'] as PortalJson;
    if (!j.containsKey('updated_at') ||
        (j['updated_at'] != null &&
            DateTime.tryParse(j['updated_at'] as String) == null)) {
      throw const FormatException();
    }
    final result = PortalSettings(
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
    if (!result.values.valid) throw const FormatException();
    return result;
  }
}
