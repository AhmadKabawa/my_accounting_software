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

class DetailPageTemplate extends StatelessWidget {
  const DetailPageTemplate({
    super.key,
    required this.titleKey,
    required this.sections,
    this.summary,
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
        AppPageHeader(titleKey: titleKey),
        if (state == AppPageState.content) ...[
          if (summary != null) summary!,
          if (actions.isNotEmpty) AppButtonGroup(buttons: actions),
          for (final section in sections) section.build(),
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
          emptyState ?? const AppEmptyState(
            icon: AppIcons.info,
            titleKey: TemplateKeys.emptyTitle,
            descriptionKey: TemplateKeys.emptyDescription,
          ),
      ],
    ),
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
