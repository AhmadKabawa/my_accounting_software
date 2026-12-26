part of 'app_page_templates.dart';

/// A titled group of related fields or values.
class AppPageSection {
  const AppPageSection({
    this.titleKey,
    this.descriptionKey,
    required this.children,
  });
  final AppKey? titleKey;
  final AppKey? descriptionKey;
  final List<Widget> children;

  Widget build() => AppCard(
    child: FormSection(
      title: titleKey,
      description: descriptionKey,
      children: children,
    ),
  );
}

/// Summary card for an entity or a posted document.
class AppDetailHeader extends StatelessWidget {
  const AppDetailHeader({
    super.key,
    required this.titleKey,
    this.identity,
    this.amount,
    this.status,
    this.actions = const [],
  });

  final AppKey titleKey;
  final Widget? identity, amount, status;
  final List<AppButton> actions;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        Wrap(
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppText(titleKey, type: AppTextType.titleLarge),
            ?status,
          ],
        ),
        ?identity,
        ?amount,
        if (actions.isNotEmpty) AppButtonGroup(buttons: actions),
      ],
    ),
  );
}

class DetailPageTemplate extends StatelessWidget {
  const DetailPageTemplate({
    super.key,
    required this.titleKey,
    required this.sections,
    this.summary,
    this.detailHeader,
    this.sideSections = const [],
    this.breadcrumb,
    this.actions = const [],
    this.state = AppPageState.content,
    this.errorKey,
    this.onRetry,
    this.emptyState,
  });
  final AppKey titleKey;
  final List<AppPageSection> sections;
  final Widget? summary;
  final AppDetailHeader? detailHeader;
  final List<AppPageSection> sideSections;
  final Widget? breadcrumb;
  final List<AppButton> actions;
  final AppPageState state;
  final AppKey? errorKey;
  final VoidCallback? onRetry;
  final Widget? emptyState;

  @override
  Widget build(BuildContext context) => AppPageBody(
    contentWidth: AppComponentSize.detailContentWidth,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.mdLg,
      children: [
        if (breadcrumb != null) breadcrumb!,
        if (state == AppPageState.content && detailHeader != null)
          detailHeader!
        else
          AppPageHeader(titleKey: titleKey),
        if (state == AppPageState.content) ...[
          if (summary != null) summary!,
          if (actions.isNotEmpty) AppButtonGroup(buttons: actions),
          if (sideSections.isEmpty)
            for (final section in sections) section.build()
          else
            _DetailSections(main: sections, side: sideSections),
        ] else if (state == AppPageState.loading)
          const AppSkeleton.block()
        else if (state == AppPageState.error) ...[
          InlineBanner(
            messageKey: errorKey ?? TemplateKeys.defaultError,
            variant: InlineBannerVariant.error,
          ),
          if (onRetry != null)
            AppButtonGroup(
              buttons: [AppButton(CommonKeys.retry, onPressed: onRetry)],
            ),
        ] else
          emptyState ??
              const AppEmptyState(
                icon: AppIcons.info,
                titleKey: TemplateKeys.emptyTitle,
                descriptionKey: TemplateKeys.emptyDescription,
              ),
      ],
    ),
  );
}

class _DetailSections extends StatelessWidget {
  const _DetailSections({required this.main, required this.side});
  final List<AppPageSection> main, side;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final gap = context.ui.spacing.mdLg;
      Widget stack(List<AppPageSection> sections) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: [for (final section in sections) section.build()],
      );
      if (!context.ui.screen.isDesktop ||
          constraints.maxWidth < ScreenEngine.compactContentBreakpoint) {
        return stack([...main, ...side]);
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: gap,
        children: [
          Expanded(child: stack(main)),
          SizedBox(
            width: AppComponentSize.detailsPanelWidth.of(context),
            child: stack(side),
          ),
        ],
      );
    },
  );
}

/// Supports immediate changes or an explicit guarded save.
class SettingsPageTemplate extends StatelessWidget {
  const SettingsPageTemplate({
    super.key,
    required this.titleKey,
    required this.sections,
    this.scope,
    this.state = AppPageState.content,
    this.errorKey,
    this.onRetry,
    this.emptyState,
    this.dirty = false,
    this.saving = false,
    this.saveEnabled = true,
    this.onDiscard,
    this.onCancel,
    this.onSave,
  });
  final AppKey titleKey;
  final List<AppPageSection> sections;
  final Widget? scope;
  final AppPageState state;
  final AppKey? errorKey;
  final VoidCallback? onRetry;
  final Widget? emptyState;
  final bool dirty;
  final bool saving;
  final bool saveEnabled;
  final VoidCallback? onDiscard;
  final VoidCallback? onCancel;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) => FormPageTemplate(
    titleKey: titleKey,
    contentWidth: AppComponentSize.settingsContentWidth,
    state: state,
    errorKey: errorKey,
    emptyState: emptyState,
    dirty: dirty,
    saving: saving,
    saveEnabled: saveEnabled,
    onDiscard: onDiscard,
    onCancel: onCancel,
    onSave: onSave,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.mdLg,
      children: [
        if (scope != null) scope!,
        if (state == AppPageState.content)
          for (final section in sections) section.build(),
        if (state == AppPageState.error && onRetry != null)
          AppButtonGroup(
            buttons: [AppButton(CommonKeys.retry, onPressed: onRetry)],
          ),
      ],
    ),
  );
}
