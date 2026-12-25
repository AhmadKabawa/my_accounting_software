part of 'product_task_screen.dart';

extension _ProductTaskNavigation on _ProductTaskScreenState {
  Map<String, AppKey> get _actions => {
    for (final module in ProductControlCatalog.arrange(
      widget.registry?.visible(widget.access.can) ?? const <ProductModule>[],
      (module) => module.id,
      ProductControlSurface.quickEdit,
    ))
      if (module.scopes.contains(_targetScope.kind)) module.id: module.title,
    if (widget.registry?.resolve('cost', widget.access.can) != null &&
        sl.isRegistered<ProductActivityRepository>())
      'history': ProductTaskKeys.history,
  };

  bool _canEditModule(String id) {
    final module = widget.registry?.resolve(id, widget.access.can);
    return !widget.readOnly && module != null && !module.readOnly &&
        module.scopes.contains(VariantScopeKind.variants) && widget.access.can(module.act);
  }

  List<String> get _tabIds => [
    for (final id in const ['cost', 'price'])
      if (_actions.containsKey(id)) id,
    if (_actions.containsKey('history')) 'history',
  ];

  Widget _header(ProductContext product, {bool busy = false}) =>
      ProductTaskTabs(
        product: product,
        ids: _tabIds,
        actions: _actions,
        selected: _historyTab ? 'history' : _module.id,
        revision: _tabRevision,
        busy: busy || _switching,
        onChanged: (id) => _switchTab(id, busy: busy),
      );

  Future<void> _switchTab(String id, {required bool busy, VariantScope<int>? scope}) async {
    if (busy || _switching || id == (_historyTab ? 'history' : _module.id)) {
      return;
    }
    final module = widget.registry?.resolve(
      id == 'history' ? 'cost' : id,
      widget.access.can,
    );
    if (module == null || !_actions.containsKey(id) ||
        !module.scopes.contains((scope ?? _targetScope).kind)) return;
    if (_controller.dirty) {
      _update(() => _switching = true);
      final discard = await showConfirmDialog(
        context,
        titleKey: ProductTaskKeys.switchTab,
        messageKey: WorkPanelKeys.confirmClose,
        confirmLabelKey: ProductTaskKeys.discardAndSwitch,
        cancelLabelKey: WorkPanelKeys.keepEditing,
      );
      if (!mounted) return;
      _update(() {
        _switching = false;
        _tabRevision++;
      });
      if (!discard) return;
      _controller.setDirty(false);
    }
    if (!mounted || !widget.access.can(module.view)) return;
    _update(() {
      _targetScope = scope ?? _targetScope;
      _module = module;
      _historyTab = id == 'history';
      _moduleData = null;
      _activity = null;
      _tabRevision++;
      _controller.open(
        module.id,
        widget.productId,
        _targetScope,
        _historyTab
            ? WorkPanelMode.history
            : widget.readOnly || module.readOnly || !widget.access.can(module.act)
            ? WorkPanelMode.readOnly
            : WorkPanelMode.action,
      );
      _controller.toggleMaximized();
    });
  }

  Widget _moduleStatus(ProductContext product, Widget child) {
    if (!_tabbed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.md,
        children: [ProductIdentityStrip(product: product), _withClose(child)],
      );
    }
    return WorkPanelShell(
      title: _module.title,
      identity: _header(product),
      scope: const SizedBox.shrink(),
      body: child,
      controller: _controller,
      saveMode: WorkPanelSaveMode.readOnly,
      onClose: _close,
      showSizeControls: false,
    );
  }

  Widget _buildHistory(ProductContext product) {
    final ids = VariantScopeResolver.resolve(_targetScope, product.scopeRows);
    if (ids.isNotEmpty && sl.isRegistered<ProductActivityRepository>()) {
      _activity ??= sl<ProductActivityRepository>().load(
        productId: product.id,
        modules: {_module.activityModule},
        variantIds: ids,
        capabilityAvailable: widget.access.can(_module.view),
        limit: 50,
      );
    }
    return WorkPanelShell(
      title: ProductTaskKeys.history,
      identity: _tabbed ? _header(product) : ProductIdentityStrip(product: product, compact: true),
      scope: const SizedBox.shrink(),
      body: _activity == null
          ? const AppText(ProductTaskKeys.activityUnavailable)
          : ProductRecentActivity(result: _activity!, product: product, limit: 50),
      controller: _controller,
      saveMode: WorkPanelSaveMode.readOnly,
      onClose: _close,
      showSizeControls: false,
    );
  }
}
