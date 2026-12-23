import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dartz/dartz.dart' show Either;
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
    listener: (_, _) => setState(() {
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
    if (product.variants.isEmpty) {
      return const AppText(ProductTaskKeys.noVariants);
    }
    final sizes = {for (final size in product.sizes) size.id: size.name};
    final order = {
      for (var i = 0; i < product.sizes.length; i++) product.sizes[i].id: i,
    };
    final colorIds = {for (final color in product.colors) color.id};
    List<ProductContextVariant> sorted(
      bool Function(ProductContextVariant) test,
    ) => product.variants.where(test).toList()
      ..sort(
        (a, b) => (order[a.sizeId] ?? order.length).compareTo(
          order[b.sizeId] ?? order.length,
        ),
      );
    final uncolored = sorted((v) => !colorIds.contains(v.colorId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.md,
      children: [
        for (final color in product.colors)
          if (sorted((v) => v.colorId == color.id) case final rows
              when rows.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: context.ui.spacing.sm,
              children: [_colorHeader(product, color), _sizeTiles(rows, sizes)],
            ),
        if (uncolored.isNotEmpty) _sizeTiles(uncolored, sizes),
      ],
    );
  }

  Widget _colorHeader(ProductContext product, ProductContextDimension color) {
    final launcher = widget.launcher;
    final canOpenCost =
        launcher != null &&
        ProductWorkPanelAccess.enabledFor(widget.access.state) &&
        launcher.canOpenCost;
    return Row(
      spacing: context.ui.spacing.sm,
      children: [
        AppColorSwatch(hex: color.swatchHex),
        Expanded(child: AppText.raw(color.name, type: AppTextType.titleSmall)),
        if (canOpenCost)
          AppIconButton(
            AppIcons.cash,
            tooltipKey: ProductTaskKeys.accountingCost,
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
    );
  }

  Widget _sizeTiles(
    List<ProductContextVariant> variants,
    Map<int, String> sizes,
  ) => Wrap(
    spacing: context.ui.spacing.sm,
    runSpacing: context.ui.spacing.sm,
    children: [
      for (final variant in variants)
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: context.ui.theme.colors.outlineVariant),
            borderRadius: context.ui.radius.md,
          ),
          child: Padding(
            padding: context.ui.padding.all(AppSpacing.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: context.ui.spacing.xs,
              children: [
                if (sizes[variant.sizeId] case final size?)
                  AppText.raw(size, type: AppTextType.titleSmall),
                AppText.raw(variant.sku, type: AppTextType.bodySmall),
                if (!variant.active)
                  AppText(
                    ProductTaskKeys.inactiveVariant,
                    type: AppTextType.bodySmall,
                    color: context.ui.theme.colors.error,
                  ),
              ],
            ),
          ),
        ),
    ],
  );
}
