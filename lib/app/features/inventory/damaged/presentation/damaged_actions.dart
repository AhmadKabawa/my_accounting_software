import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/features/purchasing/returns/presentation/routing/returns_routes.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../adjustments/domain/stock_adjustment.dart';
import '../../presentation/routing/inventory_routes.dart';
import '../../transfers/domain/stock_transfer.dart';
import '../domain/damaged_stock.dart';
import 'damaged_keys.dart';

typedef DamagedAction = ({
  AppKey label,
  AppIconData icon,
  String path,
  bool enabled,
});

List<DamagedAction> damagedActions(DamagedStock row, AccessSnapshot? access) {
  final adjustment = CountScope(access);
  final transfer = TransferScope(access);
  return [
    if (adjustment.can(CountScope.write))
      (
        label: DamagedKeys.dispose,
        icon: AppIcons.delete,
        path: InventoryRoutes.newAdjustmentPath(
          row.warehouse,
          variant: row.variant,
          reason: CountReason.damage.code,
        ),
        enabled: adjustment.operates(row.warehouse),
      ),
    if (ReturnsRoutes.canReturn(access))
      (
        label: DamagedKeys.returnSupplier,
        icon: AppIcons.purchase,
        path: ReturnsRoutes.newPath(
          warehouse: row.warehouse,
          variant: row.variant,
        ),
        enabled: ReturnsRoutes.canStartFromWarehouse(
          access,
          row.warehouse,
          row.branch,
        ),
      ),
    if (transfer.can(TransferScope.write))
      (
        label: DamagedKeys.resell,
        icon: AppIcons.warehouses,
        path: InventoryRoutes.newTransferPath(
          from: row.warehouse,
          variant: row.variant,
        ),
        enabled:
            transfer.operates(row.warehouse) &&
            transfer.warehouses.any(
              (w) => w.id != row.warehouse && w.isSellable,
            ),
      ),
  ];
}

List<AppRowAction> damagedRowActions(
  BuildContext context,
  DamagedStock row,
  AccessSnapshot? access,
  VoidCallback refresh,
) => [
  for (final action in damagedActions(row, access))
    AppRowAction(
      icon: action.icon,
      labelKey: action.label,
      disabledReasonKey: DamagedKeys.blocked,
      onPressed: !action.enabled
          ? null
          : () async {
              await context.push(action.path);
              refresh();
            },
    ),
];
