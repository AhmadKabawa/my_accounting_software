import 'package:accounting_software/app/core/localization/keys/work_panel_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:dartz/dartz.dart' show Either, Left;
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_host.dart';
import '../../domain/product_context.dart';
import '../../domain/product_activity.dart';
import '../../domain/product_activity_repository.dart';
import 'product_recent_activity.dart';
import '../../domain/product_context_repository.dart';
import '../../domain/variant_scope.dart';
import 'product_module.dart';
import 'product_identity_strip.dart';
import 'product_task_keys.dart';

class ProductTaskScreen extends StatefulWidget {
  const ProductTaskScreen({
    super.key,
    required this.productId,
    required this.module,
    required this.access,
    required this.repository,
    required this.initialScope,
    this.onClose,
    this.historyOnly = false,
    this.readOnly = false,
  });
  final int productId;
  final ProductModule module;
  final AccessCubit access;
  final ProductContextRepository repository;
  final VariantScope<int> initialScope;
  final VoidCallback? onClose;
  final bool historyOnly;
  final bool readOnly;
  @override
  State<ProductTaskScreen> createState() => _ProductTaskScreenState();
}

class _ProductTaskScreenState extends State<ProductTaskScreen> {
  late final WorkPanelController<VariantScope<int>> _controller;
  late Future<Either<Failure, ProductContext>> _context;
  Future<Either<Failure, Object?>>? _moduleData;
  Future<Either<Failure, List<ProductActivity>>>? _activity;

  @override
  void initState() {
    super.initState();
    _controller = WorkPanelController<VariantScope<int>>();
    _controller.open(
      widget.module.id,
      widget.productId,
      widget.initialScope,
      widget.historyOnly
          ? WorkPanelMode.history
          : !widget.readOnly &&
                !widget.module.readOnly &&
                widget.access.can(widget.module.act)
          ? WorkPanelMode.action
          : WorkPanelMode.readOnly,
    );
    _controller.toggleMaximized();
    _context = _loadContext();
  }

  Future<Either<Failure, ProductContext>> _loadContext() async {
    if (!widget.module.available || !widget.access.can(widget.module.view)) {
      return const Left(PermissionFailure());
    }
    return widget.repository.get(widget.productId);
  }

  Future<Either<Failure, Object?>> _loadModule() {
    if (!widget.module.available || !widget.access.can(widget.module.view)) {
      return Future.value(const Left(PermissionFailure()));
    }
    return widget.module.load(widget.productId);
  }

  void _reload() => setState(() {
    widget.repository.invalidate(widget.productId);
    _context = _loadContext();
    _moduleData = null;
    _activity = null;
  });

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) => PopScope(
      canPop: !_controller.dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _controller.dirty) _controller.requestClose();
      },
      child: _body(),
    ),
  );

  Widget _body() => BlocConsumer<AccessCubit, AccessState>(
    bloc: widget.access,
    listenWhen: (previous, current) =>
        !identical(previous.snapshot, current.snapshot),
    listener: (context, state) {
      if (state.isReady && widget.access.can(widget.module.view)) _reload();
    },
    builder: (context, _) => AppPageBody(
      child: !widget.module.available || !widget.access.can(widget.module.view)
          ? _withClose(const AppText(ProductTaskKeys.unavailable))
          : FutureBuilder<Either<Failure, ProductContext>>(
              future: _context,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return _withClose(const Center(child: AppLoadingIndicator()));
                }
                if (!snapshot.hasData)
                  return _withClose(_retry(const UnexpectedFailure(), _reload));
                return snapshot.data!.fold(
                  (failure) => _withClose(_retry(failure, _reload)),
                  (product) => _buildModule(product),
                );
              },
            ),
    ),
  );

  Widget _buildModule(ProductContext product) {
    if (const {'cost', 'quantity'}.contains(widget.module.activityModule) &&
        widget.access.can(widget.module.view) &&
        sl.isRegistered<ProductActivityRepository>()) {
      _activity ??= sl<ProductActivityRepository>().load(
        productId: product.id,
        modules: {widget.module.activityModule},
        variantIds: VariantScopeResolver.resolve(
          widget.initialScope,
          product.scopeRows,
        ),
        capabilityAvailable: true,
        limit: widget.historyOnly ? 50 : 5,
      );
    }
    if (widget.historyOnly) {
      return _withClose(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: context.ui.spacing.md,
          children: [
            ProductIdentityStrip(product: product),
            if (_activity case final activity?)
              ProductRecentActivity(
                result: activity,
                product: product,
                limit: 50,
              )
            else
              const AppText(ProductTaskKeys.activityUnavailable),
          ],
        ),
      );
    }
    _moduleData ??= _loadModule();
    return FutureBuilder<Either<Failure, Object?>>(
      future: _moduleData,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: context.ui.spacing.md,
            children: [
              ProductIdentityStrip(product: product),
              _withClose(const Center(child: AppLoadingIndicator())),
            ],
          );
        }
        Widget failed(Failure failure) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: context.ui.spacing.md,
          children: [
            ProductIdentityStrip(product: product),
            _withClose(
              _retry(failure, () => setState(() => _moduleData = null)),
            ),
          ],
        );
        if (!snapshot.hasData) return failed(const UnexpectedFailure());
        return snapshot.data!.fold(
          failed,
          (data) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: context.ui.spacing.md,
            children: [
              ProductIdentityStrip(product: product),
              WorkPanelHost(
                content: const SizedBox.shrink(),
                controller: _controller,
                panel: widget.module.buildPanel(
                  ProductModuleRequest(
                    product: product,
                    initialScope: widget.initialScope,
                    readOnly:
                        widget.readOnly ||
                        widget.module.readOnly ||
                        !widget.access.can(widget.module.act),
                    controller: _controller,
                    invalidate: _reload,
                    onClose: () {
                      if (widget.onClose case final close?) {
                        close();
                      } else if (context.canPop())
                        context.pop();
                    },
                  ),
                  data,
                ),
              ),
              if (_activity case final activity?)
                ProductRecentActivity(result: activity, product: product),
            ],
          ),
        );
      },
    );
  }

  Widget _withClose(Widget child) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.sm,
    children: [
      child,
      if (widget.onClose != null)
        AppButton(WorkPanelKeys.close, onPressed: widget.onClose),
    ],
  );

  Widget _retry(Failure failure, VoidCallback retry) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: context.ui.spacing.sm,
    children: [
      AppText(failure.messageKey),
      AppButton(CommonKeys.retry, onPressed: retry),
    ],
  );
}
