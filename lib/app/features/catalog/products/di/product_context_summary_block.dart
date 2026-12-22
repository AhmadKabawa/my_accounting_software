import 'dart:async';
import 'package:dartz/dartz.dart' show Either;
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_identity_strip.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';

/// Pilot summary: lightweight context, no pricing, barcode or inventory load.
class ProductContextSummaryBlock extends StatefulWidget {
  const ProductContextSummaryBlock({super.key, required this.scope});
  final ProductDetailsScope scope;

  @override
  State<ProductContextSummaryBlock> createState() =>
      _ProductContextSummaryBlockState();
}

class _ProductContextSummaryBlockState
    extends State<ProductContextSummaryBlock> {
  Future<Either<Failure, ProductContext>>? _future;
  StreamSubscription<ProductDetailsEvent>? _events;

  void _load() {
    final id = widget.scope.productId;
    if (id == null ||
        !sl<AccessCubit>().can(const Permission('catalog.view'))) {
      _future = null;
      return;
    }
    _future = sl<ProductContextRepository>().get(id);
  }

  @override
  void initState() {
    super.initState();
    _load();
    _events = widget.scope.events?.stream.listen((event) {
      if (event is SaveCompleted && mounted) {
        final id = widget.scope.productId;
        if (id != null) sl<ProductContextRepository>().invalidate(id);
        setState(_load);
      }
    });
  }

  @override
  void dispose() {
    _events?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_future == null ||
        !sl<AccessCubit>().can(const Permission('catalog.view'))) {
      return const InlineBanner(
        messageKey: SalesUnitsKeys.summaryNoPermission,
        variant: InlineBannerVariant.warning,
      );
    }
    return FutureBuilder<Either<Failure, ProductContext>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const AppSkeleton.tableRow(columns: 2);
        }
        final result = snapshot.data;
        if (result == null) {
          return const InlineBanner(
            messageKey: SalesUnitsKeys.viewStateUnavailable,
            variant: InlineBannerVariant.error,
          );
        }
        return result.fold(
          (failure) => InlineBanner(
            messageKey: failure.messageKey,
            variant: InlineBannerVariant.error,
          ),
          (product) => ProductIdentityStrip(product: product),
        );
      },
    );
  }
}
