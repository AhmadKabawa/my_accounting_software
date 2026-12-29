import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';

import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_cost_line_adapter.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_task_launcher.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import '../../domain/costs_query.dart';
import '../../domain/product_cost_list_repository.dart';
import '../cubit/product_cost_list_cubit.dart';
import '../localization/costs_keys.dart';
import 'cost_record_cells.dart';
import 'product_cost_variants.dart';

class ProductCostDataSection extends StatefulWidget {
  const ProductCostDataSection({super.key, required this.data});

  final CrudDataContext<ProductCostRow, CostsQuery, ProductCostListCubit> data;

  @override
  State<ProductCostDataSection> createState() => _ProductCostDataSectionState();
}

class _ProductCostDataSectionState extends State<ProductCostDataSection> {
  final _expanded = <int>{};
  int _revision = 0;

  @override
  void didUpdateWidget(covariant ProductCostDataSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.query != widget.data.query) _expanded.clear();
  }

  Widget _line(BuildContext context, ProductCostRow row) {
    final launcher = sl.isRegistered<ProductTaskLauncher>()
        ? sl<ProductTaskLauncher>()
        : null;
    return sl<ProductCostLineAdapter>().costLine(
      productId: row.id,
      identity: AppText.raw(row.name, type: AppTextType.titleSmall),
      measures: row.measures,
      expanded: _expanded.contains(row.id),
      onToggle: () => setState(() {
        if (!_expanded.remove(row.id)) _expanded.add(row.id);
      }),
      onOpenCost:
          launcher == null ||
              !launcher.canOpenCost ||
              !AppConfig.workPanelCostBatch ||
              !sl.isRegistered<AccessCubit>() ||
              !sl<AccessCubit>().can(const Permission('costs.manage'))
          ? null
          : (ids) async {
              await launcher.open(
                context,
                moduleId: 'cost',
                productId: row.id,
                scope: ids,
              );
              if (!mounted) return;
              setState(() => _revision++);
              widget.data.onRetry();
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final columns = [
      DataTableColumn<ProductCostRow>(
        labelKey: CostsKeys.product,
        sortKey: 'product_name',
        priority: DataTableColumnPriority.primary,
        flex: 2,
        cellBuilder: _line,
      ),
      DataTableColumn<ProductCostRow>(
        labelKey: CostsKeys.updatedAt,
        sortKey: 'updated_at',
        cellBuilder: (_, row) => AppDateText(value: row.updatedAt),
      ),
    ];
    return CrudDataSection<ProductCostRow, CostsQuery, ProductCostListCubit>(
      data: data,
      columns: columns,
      labels: const CrudLabels(edit: CostsKeys.editCost),
      cardBuilder: (context, row) => costRecordCard(context, row, columns),
      expansion: DataRowExpansion(
        expandedIds: Set.unmodifiable(_expanded),
        builder: (_, row) => ProductCostVariantsSection(
          key: ValueKey((row.id, data.query.currencyId, _revision)),
          repository: data.cubit.repository,
          productId: row.id,
          currencyId: data.query.currencyId,
        ),
      ),
      icon: AppIcons.payment,
      emptyTitleKey: CostsKeys.empty,
      emptyDescriptionKey: CostsKeys.emptyDescription,
      noResultsTitleKey: CostsKeys.noResults,
      noResultsDescriptionKey: CostsKeys.clearFiltersHint,
    );
  }
}
