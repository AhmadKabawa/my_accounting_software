part of 'app_page_templates.dart';

/// T3 form frame. The screen owns fields, validation and business state.
///
/// [child] may be an ordinary form widget, which this template makes
/// scrollable, or a [ScrollView] such as [ListView], which is used directly
/// to avoid nesting scroll views.
class FormPageTemplate extends StatefulWidget {
  const FormPageTemplate({
    super.key,
    required this.titleKey,
    required this.child,
    this.state = AppPageState.content,
    this.errorKey,
    this.emptyState,
    this.dirty = false,
    this.onDiscard,
    this.onSave,
    this.onCancel,
    this.saveEnabled = true,
    this.saveLabelKey = TemplateKeys.save,
    this.cancelLabelKey = CommonKeys.cancel,
    this.cancelIcon,
    this.saving = false,
    this.footerSummary,
    this.contentWidth = AppComponentSize.formContentWidth,
    this.layoutBuilder,
  });

  final AppKey titleKey;
  final Widget child;
  final AppPageState state;
  final AppKey? errorKey;
  final Widget? emptyState;
  final bool dirty;
  final VoidCallback? onDiscard;
  final VoidCallback? onSave;
  final VoidCallback? onCancel;
  final bool saveEnabled;
  final AppKey saveLabelKey;
  final AppKey cancelLabelKey;
  final AppIconData? cancelIcon;
  final bool saving;

  /// Optional fixed content immediately before the action bar.
  final Widget? footerSummary;
  final AppComponentSize contentWidth;

  /// Optional document layout. The template still owns navigation guards
  /// and builds the same header, state content, summary and actions.
  final Widget Function(
    BuildContext context,
    Widget header,
    Widget body,
    Widget footer,
  )?
  layoutBuilder;

  @override
  State<FormPageTemplate> createState() => _FormPageTemplateState();
}

class _FormPageTemplateState extends State<FormPageTemplate> {
  UnsavedChangesGuard? _guard;
  int? _guardBranchIndex;
  bool _discarded = false;

  bool get _isDirty => widget.dirty && !_discarded;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = UnsavedChangesGuardScope.maybeOf(context);
    if (scope == null) {
      _guard?.unregister(this);
      _guard = null;
      _guardBranchIndex = null;
      return;
    }
    if (!identical(_guard, scope.guard)) {
      _guard?.unregister(this);
      _guard = scope.guard;
      _guardBranchIndex = scope.activeBranchIndex;
    } else {
      // A branch keeps its State in indexedStack; retain the branch index
      // captured when this form was first mounted.
      _guardBranchIndex ??= scope.activeBranchIndex;
    }
    _syncGuardRegistration();
  }

  @override
  void didUpdateWidget(FormPageTemplate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.dirty || !oldWidget.dirty) _discarded = false;
    _syncGuardRegistration();
  }

  void _syncGuardRegistration() {
    final guard = _guard;
    final branchIndex = _guardBranchIndex;
    if (guard == null || branchIndex == null) return;
    guard.updateForm(
      key: this,
      branchIndex: branchIndex,
      dirty: _isDirty || widget.saving,
      confirm: _confirmLeave,
      discard: _discardForm,
    );
  }

  Future<bool> _confirmLeave() async {
    if (widget.saving) return false;
    if (!_isDirty) return true;
    final confirmed = await showConfirmDialog(
      context,
      titleKey: widget.titleKey,
      messageKey: TemplateKeys.unsavedChanges,
      severity: ConfirmDialogSeverity.warning,
    );
    return confirmed;
  }

  void _discardForm() {
    if (!_isDirty || !mounted || widget.saving) return;
    setState(() => _discarded = true);
    _syncGuardRegistration();
    widget.onDiscard?.call();
  }

  @override
  void dispose() {
    _guard?.unregister(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isDirty && !widget.saving,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || widget.saving || !_isDirty) return;
        final navigator = Navigator.of(context);
        final leave = await _confirmLeave();
        if (leave && mounted && navigator.mounted && !widget.saving) {
          // Navigator.pop bypasses this PopScope's canPop check.
          _discardForm();
          navigator.pop();
        }
      },
      child:
          widget.layoutBuilder?.call(
            context,
            AppPageHeader(titleKey: widget.titleKey),
            _stateBody(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: _footer(),
            ),
          ) ??
          Padding(
            // Use the AppPageBody horizontal gutter; AppPageHeader owns its
            // vertical padding, and the bounded body retains its single scroll.
            padding: context.ui.padding.directional(
              start: AppSpacing.md,
              end: AppSpacing.md,
              bottom: AppSpacing.md,
            ),
            child: Align(
              alignment: AlignmentDirectional.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: widget.contentWidth.of(context),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppPageHeader(titleKey: widget.titleKey),
                    widget.state == AppPageState.error
                        ? InlineBanner(
                            messageKey:
                                widget.errorKey ?? TemplateKeys.defaultError,
                            variant: InlineBannerVariant.error,
                          )
                        : const SizedBox.shrink(),
                    Expanded(child: _scrollableBody()),
                    ..._footer(),
                  ],
                ),
              ),
            ),
          ),
    );
  }

  List<Widget> _footer() => [
    if (widget.footerSummary case final summary?)
      Padding(
        padding: context.ui.padding.only(top: AppSpacing.sm),
        child: summary,
      ),
    if (widget.onSave != null || widget.onCancel != null)
      Padding(
        padding: context.ui.padding.only(top: AppSpacing.sm),
        child: FormActionBar(
          onSave: widget.onSave,
          onCancel: widget.onCancel,
          saveEnabled:
              widget.saveEnabled && widget.state == AppPageState.content,
          saveLabelKey: widget.saveLabelKey,
          cancelLabelKey: widget.cancelLabelKey,
          cancelIcon: widget.cancelIcon,
          saving: widget.saving,
        ),
      ),
  ];

  Widget _emptyState() => AppEmptyState(
    icon: AppIcons.info,
    titleKey: TemplateKeys.emptyTitle,
    descriptionKey: TemplateKeys.emptyDescription,
  );

  Widget _stateBody() => switch (widget.state) {
    AppPageState.loading => const Column(
      children: [AppSkeleton.line(), AppSkeleton.block()],
    ),
    AppPageState.empty => widget.emptyState ?? _emptyState(),
    AppPageState.error || AppPageState.content => widget.child,
  };

  Widget _scrollableBody() {
    final body = _stateBody();
    if (body is ScrollView) return body;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: body,
        ),
      ),
    );
  }
}
