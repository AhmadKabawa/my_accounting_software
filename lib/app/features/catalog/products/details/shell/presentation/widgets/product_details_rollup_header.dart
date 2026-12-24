import 'dart:async';

import 'package:dartz/dartz.dart' show Either;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_task_launcher.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/product_details_sales_tabs_mapper.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_rollup_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_profile.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_task_keys.dart';

class ProductDetailsRollupHeader extends StatelessWidget {
  const ProductDetailsRollupHeader({super.key, required this.scope});

  final ProductDetailsScope scope;

  static bool belongsInTabHeader(ProductDetailsLocation location) =>
      switch (ProductDetailsSalesTabsMapper.tabFromLocation(location)) {
        SalesUnitsTab.variants ||
        SalesUnitsTab.price ||
        SalesUnitsTab.quantity => true,
        _ => false,
      };

  @override
  Widget build(BuildContext context) {
    final id = scope.productId;
    if (id == null ||
        !sl.isRegistered<AccessCubit>() ||
        !sl.isRegistered<ProductContextRepository>()) {
      return const SizedBox.shrink();
    }
    final access = sl<AccessCubit>();
    return BlocBuilder<AccessCubit, AccessState>(
      bloc: access,
      builder: (context, state) {
        if (!state.isReady ||
            !access.canAny(const [
              Permission('catalog.view'),
              Permission('catalog.manage'),
            ])) {
          return const SizedBox.shrink();
        }
        return _ProductDetailsMeasures(
          key: ValueKey((scope, id, state.snapshot, state.selectedBranchId)),
          scope: scope,
          productId: id,
          branchId: state.selectedBranchId,
        );
      },
    );
  }
}

class _ProductDetailsMeasures extends StatefulWidget {
  const _ProductDetailsMeasures({
    super.key,
    required this.scope,
    required this.productId,
    required this.branchId,
  });

  final ProductDetailsScope scope;
  final int productId;
  final int? branchId;

  @override
  State<_ProductDetailsMeasures> createState() =>
      _ProductDetailsMeasuresState();
}

class _ProductDetailsMeasuresState extends State<_ProductDetailsMeasures> {
  late Future<Either<Failure, ProductContext>> _result;
  StreamSubscription<ProductDetailsEvent>? _events;
  bool _expanded = false;

  ProductContextRepository get _repository => sl<ProductContextRepository>();

  Future<Either<Failure, ProductContext>> _load() =>
      _repository.getWithRollups(widget.productId, branchId: widget.branchId);

  @override
  void initState() {
    super.initState();
    _result = _load();
    _events = widget.scope.events?.stream.listen((event) {
      if (event is SaveCompleted && mounted) _refresh();
    });
  }

  void _refresh() {
    _repository.invalidate(widget.productId);
    setState(() => _result = _load());
  }

  @override
  void dispose() {
    _events?.cancel();
    super.dispose();
  }

  VoidCallback? _actionFor(ProductRollup rollup) {
    final module = switch (rollup.measure) {
      ProductRollupMeasure.price => 'price',
      ProductRollupMeasure.quantity => 'quantity',
      ProductRollupMeasure.averageCost => 'cost',
      _ => null,
    };
    if (module == null ||
        rollup.variantIds.isEmpty ||
        rollup.variantIds.length != rollup.variantCount ||
        !sl.isRegistered<ProductTaskLauncher>()) {
      return null;
    }
    final launcher = sl<ProductTaskLauncher>();
    if (!launcher.canOpen(module)) return null;
    final access = sl<AccessCubit>();
    if (module == 'price' && (!AppConfig.workPanelPriceBatch ||
        !access.can(const Permission('pricing.manage')))) return null;
    if (module == 'cost' && (!AppConfig.workPanelCostBatch ||
        !access.can(const Permission('costs.manage')))) return null;
    return () async {
      await launcher.open(
        context,
        moduleId: module,
        productId: widget.productId,
        scope: rollup.variantIds,
      );
      if (mounted) _refresh();
    };
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<Either<Failure, ProductContext>>(
        future: _result,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const AppCard(child: AppSkeleton.tableRow(columns: 2));
          }
          final product = snapshot.data?.fold(
            (_) => null,
            (product) => product,
          );
          final access = sl<AccessCubit>();
          final rollups = [
            for (final measure in product?.rollups ?? const <ProductRollup>[])
              if (switch (measure.measure) {
                ProductRollupMeasure.price => access.canAny(const [
                  Permission('sales.view'),
                  Permission('pricing.manage'),
                ]),
                ProductRollupMeasure.quantity => access.can(
                  const Permission('inventory.view'),
                ),
                ProductRollupMeasure.averageCost => access.can(
                  const Permission('costs.view'),
                ),
                _ => false,
              })
                measure,
          ];
          if (product != null && rollups.isEmpty) return const SizedBox.shrink();
          final desktop = context.ui.screen.isDesktop;
          return AppCard(
            child: ProductLine(
              identity: const AppText(ProductTaskKeys.shownMeasures),
              profile: ProductLineProfile.details,
              rollups: rollups,
              unavailable: product == null,
              expanded: _expanded,
              showAllMeasures: desktop || _expanded,
              showDetailsKey: ProductTaskKeys.showAllMeasures,
              hideDetailsKey: ProductTaskKeys.hideExtraMeasures,
              onToggle: desktop || rollups.length <= 2
                  ? null
                  : () => setState(() => _expanded = !_expanded),
              actionForMeasure: _actionFor,
            ),
          );
        },
      );
}
