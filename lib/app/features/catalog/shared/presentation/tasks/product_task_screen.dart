import 'package:accounting_software/app/core/localization/keys/work_panel_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_shell.dart';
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
import 'product_task_tabs.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_control_catalog.dart';

part 'product_task_screen_tabs.part.dart';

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
    this.registry,
  });
  final int productId;
  final ProductModule module;
  final AccessCubit access;
  final ProductContextRepository repository;
  final VariantScope<int> initialScope;
  final VoidCallback? onClose;
  final bool historyOnly;
  final bool readOnly;
  final ProductModuleRegistry? registry;
  @override
  State<ProductTaskScreen> createState() => _ProductTaskScreenState();
}

class _ProductTaskScreenState extends State<ProductTaskScreen> {
  late final WorkPanelController<VariantScope<int>> _controller;
  late Future<Either<Failure, ProductContext>> _context;
  Future<Either<Failure, Object?>>? _moduleData;
  Future<Either<Failure, List<ProductActivity>>>? _activity;
  late ProductModule _module;
  late VariantScope<int> _targetScope;
  bool _historyTab = false;
  bool _switching = false;
  int _tabRevision = 0;

  bool get _tabbed => widget.registry != null && !widget.historyOnly;
  bool get _history => widget.historyOnly || _historyTab;

  @override
  void initState() {
    super.initState();
    _module = widget.module;
    _targetScope = widget.initialScope;
    _controller = WorkPanelController<VariantScope<int>>();
    _controller.open(
      _module.id,
      widget.productId,
      widget.initialScope,
      _history
          ? WorkPanelMode.history
          : !widget.readOnly &&
                !_module.readOnly &&
                widget.access.can(_module.act)
          ? WorkPanelMode.action
          : WorkPanelMode.readOnly,
    );
    _controller.toggleMaximized();
    _context = _loadContext();
  }

  Future<Either<Failure, ProductContext>> _loadContext() async {
    if (!_module.available || !widget.access.can(_module.view)) {
      return const Left(PermissionFailure());
    }
    return widget.repository.get(widget.productId);
  }

  Future<Either<Failure, Object?>> _loadModule() {
    if (!_module.available || !widget.access.can(_module.view)) {
      return Future.value(const Left(PermissionFailure()));
    }
    return _module.load(widget.productId);
  }

  void _update(VoidCallback change) => setState(change);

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
        !identical(previous.snapshot, current.snapshot) ||
        previous.selectedBranchId != current.selectedBranchId,
    listener: (context, state) {
      if (state.isReady && widget.access.can(_module.view)) _reload();
    },
    builder: (context, _) {
      final child = !_module.available || !widget.access.can(_module.view)
          ? _withClose(const AppText(ProductTaskKeys.unavailable))
          : FutureBuilder<Either<Failure, ProductContext>>(
              future: _context,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return _withClose(const Center(child: AppLoadingIndicator()));
                }
                if (!snapshot.hasData) {
                  return _withClose(_retry(const UnexpectedFailure(), _reload));
                }
                return snapshot.data!.fold(
                  (failure) => _withClose(_retry(failure, _reload)),
                  (product) => _buildModule(product),
                );
              },
            );
      return _tabbed || _history ? child : AppPageBody(child: child);
    },
  );

  Widget _buildModule(ProductContext product) {
    if (_history) return _buildHistory(product);
    if (_module.activityModule == 'quantity' &&
        widget.access.can(_module.view) &&
        sl.isRegistered<ProductActivityRepository>()) {
      _activity ??= sl<ProductActivityRepository>().load(
        productId: product.id,
        modules: {_module.activityModule},
        variantIds: VariantScopeResolver.resolve(
          _targetScope,
          product.scopeRows,
        ),
        capabilityAvailable: true,
        limit: 5,
      );
    }
    _moduleData ??= _loadModule();
    return FutureBuilder<Either<Failure, Object?>>(
      future: _moduleData,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _moduleStatus(product, const Center(child: AppLoadingIndicator()));
        }
        Widget failed(Failure failure) => _moduleStatus(
          product,
          _retry(failure, () => setState(() => _moduleData = null)),
        );
        if (!snapshot.hasData) return failed(const UnexpectedFailure());
        return snapshot.data!.fold(
          failed,
          (data) {
            final panel = WorkPanelHost(
              content: const SizedBox.shrink(),
              controller: _controller,
              panel: KeyedSubtree(
                key: ValueKey(_module.id),
                child: _module.buildPanel(
                  ProductModuleRequest(
                    product: product,
                    initialScope: _targetScope,
                    readOnly: widget.readOnly || _module.readOnly ||
                        !widget.access.can(_module.act),
                    controller: _controller,
                    invalidate: _reload,
                    onClose: _close,
                    header: _tabbed ? (busy) => _header(product, busy: busy) : null,
                    onScopeChanged: (scope) => _targetScope = scope,
                    activity: _activity == null ? null : ProductRecentActivity(
                      result: _activity!, product: product,
                    ),
                    canEditModule: _canEditModule,
                    openScoped: (id, ids) => _switchTab(
                      id, busy: false, scope: Variants<int>(ids),
                    ),
                  ),
                  data,
                ),
              ),
            );
            if (_tabbed) return panel;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: context.ui.spacing.md,
              children: [
                ProductIdentityStrip(product: product),
                panel,
              ],
            );
          },
        );
      },
    );
  }

  void _close() {
    if (widget.onClose case final close?) {
      close();
    } else if (context.canPop()) {
      context.pop();
    }
  }

  Widget _withClose(Widget child) => _tabbed || _history ? WorkPanelShell(
    title: _module.title,
    identity: const SizedBox.shrink(),
    scope: const SizedBox.shrink(),
    body: child,
    controller: _controller,
    saveMode: WorkPanelSaveMode.readOnly,
    onClose: _close,
    showSizeControls: false,
  ) : Column(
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
