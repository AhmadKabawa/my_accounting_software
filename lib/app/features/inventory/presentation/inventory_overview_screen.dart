import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_module_overview/app_module_overview_template.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/inventory/domain/inventory_models.dart';
import 'package:accounting_software/app/features/inventory/adjustments/domain/stock_adjustment.dart';
import 'package:accounting_software/app/features/inventory/adjustments/presentation/count_keys.dart';
import 'package:accounting_software/app/features/inventory/presentation/inventory_keys.dart';
import 'package:accounting_software/app/features/inventory/presentation/routing/inventory_routes.dart';
import 'package:accounting_software/app/features/inventory/damaged/presentation/damaged_keys.dart';
import 'package:accounting_software/app/features/inventory/transfers/domain/stock_transfer.dart';
import 'package:accounting_software/app/features/inventory/transfers/presentation/transfer_keys.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/domain/reorder_level.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/reorder_keys.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/routing/reorder_routes.dart';

/// Searchable, permission-aware landing page for the inventory module.
class InventoryOverviewScreen extends StatelessWidget {
  const InventoryOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    final snapshot = access.state.isReady ? access.state.snapshot : null;
    final inventory = InventoryScope(snapshot);
    final transfers = TransferScope(snapshot);
    final counts = CountScope(snapshot);
    final reorder = ReorderScope(snapshot);

    return AppModuleOverviewTemplate(
      titleKey: NavKeys.inventory,
      subtitle: const AppText(InventoryKeys.overviewSubtitle),
      searchLabelKey: InventoryKeys.overviewSearch,
      searchHintKey: InventoryKeys.overviewSearchHint,
      noResultsKey: InventoryKeys.overviewNoResults,
      sections: [
        if (inventory.canRead || reorder.can(ReorderScope.read))
          AppModuleOverviewSection(
            titleKey: InventoryKeys.overviewStockGroup,
            entries: [
              if (inventory.canRead)
                AppModuleOverviewEntry(
                  icon: AppIcons.stockBalances,
                  titleKey: InventoryKeys.balances,
                  descriptionKey: InventoryKeys.overviewBalancesDescription,
                  onOpen: () => context.go(InventoryRoutes.balances.path),
                ),
              if (inventory.canRead)
                AppModuleOverviewEntry(
                  icon: AppIcons.damagedStock,
                  titleKey: DamagedKeys.title,
                  descriptionKey: InventoryKeys.overviewDamagedDescription,
                  onOpen: () => context.go(InventoryRoutes.damaged.path),
                ),
              if (reorder.can(ReorderScope.read))
                AppModuleOverviewEntry(
                  icon: AppIcons.reorderLevels,
                  titleKey: ReorderKeys.title,
                  descriptionKey: InventoryKeys.overviewReorderDescription,
                  onOpen: () => context.go(ReorderRoutes.list.path),
                ),
            ],
          ),
        if (transfers.canRead || counts.canRead)
          AppModuleOverviewSection(
            titleKey: InventoryKeys.overviewOperationsGroup,
            entries: [
              if (transfers.canRead)
                AppModuleOverviewEntry(
                  icon: AppIcons.stockTransfers,
                  titleKey: TransferKeys.title,
                  descriptionKey: InventoryKeys.overviewTransfersDescription,
                  onOpen: () => context.go(InventoryRoutes.transfers.path),
                ),
              if (counts.canRead)
                AppModuleOverviewEntry(
                  icon: AppIcons.stockCounts,
                  titleKey: CountKeys.title,
                  descriptionKey: InventoryKeys.overviewCountsDescription,
                  onOpen: () => context.go(InventoryRoutes.adjustments.path),
                ),
            ],
          ),
      ],
    );
  }
}
