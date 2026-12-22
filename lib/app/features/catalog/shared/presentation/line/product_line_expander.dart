import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_task_launcher.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_work_panel_access.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../../domain/product_context.dart';
import '../../domain/product_context_repository.dart';
import '../../domain/variant_scope.dart';
import '../tasks/product_task_keys.dart';

/// Constructed only when an expanded row is visible.
class ProductLineExpander extends StatefulWidget {
  const ProductLineExpander({
    super.key,
    required this.productId,
    required this.repository,
    required this.access,
    this.launcher,
    this.onTaskClosed,
  });
  final int productId;
  final ProductContextRepository repository;
  final AccessCubit access;
  final ProductTaskLauncher? launcher;
  final VoidCallback? onTaskClosed;

  @override
  State<ProductLineExpander> createState() => _ProductLineExpanderState();
}

class _ProductLineExpanderState extends State<ProductLineExpander> {
  late Future<Either<Failure, ProductContext>> _result;

  @override
  void initState() {
    super.initState();
    _result = widget.repository.get(widget.productId);
  }

  void _reload() => setState(() {
    widget.repository.invalidate(widget.productId);
    _result = widget.repository.get(widget.productId);
  });

  @override
  Widget build(BuildContext context) => BlocConsumer<AccessCubit, AccessState>(
    bloc: widget.access,
    listenWhen: (previous, current) =>
        !identical(previous.snapshot, current.snapshot),
    listener: (_, __) => setState(() {
      _result = widget.repository.get(widget.productId);
    }),
    builder: (context, state) {
      if (!state.isReady) return const SizedBox.shrink();
      return FutureBuilder<Either<Failure, ProductContext>>(
        future: _result,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: AppLoadingIndicator());
          }
          return snapshot.data?.fold(
                (failure) => _error(context, failure.messageKey),
                _details,
              ) ??
              _error(context, ProductTaskKeys.unavailable);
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

  Widget _details(ProductContext product) {
    final colors = {for (final color in product.colors) color.id: color.name};
    final launcher = widget.launcher;
    final canCost =
        launcher != null &&
        ProductWorkPanelAccess.enabledFor(widget.access.state) &&
        launcher.canOpenCost;
    final sizes = {for (final size in product.sizes) size.id: size.name};
    if (product.variants.isEmpty)
      return const AppText(ProductTaskKeys.unavailable);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        if (canCost && launcher != null)
          for (final color in product.colors)
            Row(
              children: [
                Expanded(child: AppText.raw(color.name)),
                AppButton(
                  ProductTaskKeys.accountingCost,
                  onPressed: () async {
                    final ids = VariantScopeResolver.resolve(
                      ByColors<int>({color.id}),
                      product.scopeRows,
                    );
                    if (ids.isEmpty) return;
                    await launcher.open(
                      context,
                      moduleId: 'cost',
                      productId: product.id,
                      scope: ids,
                    );
                    if (mounted) {
                      _reload();
                      widget.onTaskClosed?.call();
                    }
                  },
                ),
              ],
            ),
        for (final variant in product.variants)
          Wrap(
            spacing: context.ui.spacing.md,
            runSpacing: context.ui.spacing.xs,
            children: [
              if (colors[variant.colorId] case final color?) AppText.raw(color),
              if (sizes[variant.sizeId] case final size?) AppText.raw(size),
              AppText.raw(variant.sku, type: AppTextType.bodySmall),
            ],
          ),
      ],
    );
  }
}
