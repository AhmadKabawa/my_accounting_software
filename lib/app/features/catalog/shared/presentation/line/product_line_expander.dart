import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'product_variant_matrix.dart';
import 'package:dartz/dartz.dart' show Either;
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_task_launcher.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../../domain/product_context.dart';
import '../../domain/product_context_repository.dart';
import '../../domain/product_variant_facts_repository.dart';
import '../tasks/product_task_keys.dart';

typedef _ExpandedData = (
  Either<Failure, ProductContext>,
  Either<Failure, Map<int, ProductVariantFacts>>?,
);

/// Constructed only when an expanded row is visible.
class ProductLineExpander extends StatefulWidget {
  const ProductLineExpander({
    super.key,
    required this.productId,
    required this.repository,
    required this.access,
    this.facts,
    this.launcher,
    this.onTaskClosed,
    this.onTaskModuleClosed,
    this.refreshRevision = 0,
  });
  final int productId;
  final ProductContextRepository repository;
  final AccessCubit access;
  final ProductVariantFactsRepository? facts;
  final ProductTaskLauncher? launcher;
  final VoidCallback? onTaskClosed;
  final ValueChanged<String>? onTaskModuleClosed;
  final int refreshRevision;

  @override
  State<ProductLineExpander> createState() => _ProductLineExpanderState();
}

class _ProductLineExpanderState extends State<ProductLineExpander> {
  late Future<_ExpandedData> _result;
  bool _preserveDuringRefresh = false;

  @override
  void initState() {
    super.initState();
    _result = _load();
  }

  Future<_ExpandedData> _load() async {
    final access = widget.access;
    final product = widget.repository.get(widget.productId);
    final facts =
        access.canAny(const [
          Permission('sales.view'),
          Permission('pricing.manage'),
          Permission('inventory.view'),
          Permission('costs.view'),
        ])
        ? widget.facts?.load(
            widget.productId,
            branchId: access.state.selectedBranchId,
          )
        : null;
    return (await product, await facts);
  }

  @override
  void didUpdateWidget(ProductLineExpander oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.productId != oldWidget.productId) {
      _reload();
    } else if (widget.refreshRevision != oldWidget.refreshRevision) {
      _reload(preserve: true);
    }
  }

  void _reload({bool preserve = false}) => setState(() {
    _preserveDuringRefresh = preserve;
    widget.repository.invalidate(widget.productId);
    _result = _load();
  });

  @override
  Widget build(BuildContext context) => BlocConsumer<AccessCubit, AccessState>(
    bloc: widget.access,
    listenWhen: (previous, current) =>
        !identical(previous.snapshot, current.snapshot) ||
        previous.selectedBranchId != current.selectedBranchId,
    listener: (_, _) => setState(() {
      _preserveDuringRefresh = false;
      _result = _load();
    }),
    builder: (context, state) {
      if (!state.isReady) return const SizedBox.shrink();
      return FutureBuilder<_ExpandedData>(
        future: _result,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done &&
              (!_preserveDuringRefresh || !snapshot.hasData)) {
            return const Center(child: AppLoadingIndicator());
          }
          final data = snapshot.data;
          if (data == null) return _error(context, ProductTaskKeys.unavailable);
          final content = data.$1.fold(
            (failure) => _error(context, failure.messageKey),
            (product) => _details(product, data.$2),
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (snapshot.connectionState != ConnectionState.done)
                const Center(child: AppLoadingIndicator())
              else
                const SizedBox.shrink(),
              content,
            ],
          );
        },
      );
    },
  );

  Widget _error(BuildContext context, AppKey key) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: context.ui.spacing.sm,
    children: [
      AppText(key),
      AppButton(CommonKeys.retry, onPressed: _reload),
    ],
  );

  Widget _details(
    ProductContext product,
    Either<Failure, Map<int, ProductVariantFacts>>? facts,
  ) {
    if (product.variants.isEmpty) {
      return const AppText(
        ProductTaskKeys.noVariants,
        key: ValueKey('product-line-no-variants'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.md,
      children: [
        if (facts?.isLeft() == true)
          _error(context, ProductTaskKeys.rollupsUnavailable),
        ProductVariantMatrix(
          product: product,
          facts:
              facts?.fold((_) => null, (values) => values) ??
              const <int, ProductVariantFacts>{},
          actionFor: (moduleId, variantId) =>
              _taskAction(moduleId, {variantId}),
          onEditPrice: _canEdit('price')
              ? (ids) => _taskAction('price', ids)?.call()
              : null,
          onEditCost: _canEdit('cost')
              ? (ids) => _taskAction('cost', ids)?.call()
              : null,
        ),
      ],
    );
  }

  bool _canEdit(String moduleId) => switch (moduleId) {
    'price' => AppConfig.workPanelPriceBatch &&
        (widget.launcher?.canOpen('price') ?? false) &&
        widget.access.can(const Permission('pricing.manage')),
    'cost' => AppConfig.workPanelCostBatch &&
        (widget.launcher?.canOpenCost ?? false) &&
        widget.access.can(const Permission('costs.manage')),
    _ => false,
  };

  VoidCallback? _taskAction(String moduleId, Set<int> scope) {
    final launcher = widget.launcher;
    final allowed =
        launcher != null &&
        widget.access.state.isReady &&
        (moduleId == 'cost'
            ? launcher.canOpenCost
            : launcher.canOpen(moduleId));
    if (!allowed || (moduleId != 'quantity' && !_canEdit(moduleId))) {
      return null;
    }
    return () async {
      if (moduleId != 'quantity' && !_canEdit(moduleId)) return;
      await launcher.open(
        context,
        moduleId: moduleId,
        productId: widget.productId,
        scope: scope,
      );
      if (mounted) {
        _reload(preserve: moduleId == 'price' || moduleId == 'cost');
        widget.onTaskClosed?.call();
        widget.onTaskModuleClosed?.call(moduleId);
      }
    };
  }
}
