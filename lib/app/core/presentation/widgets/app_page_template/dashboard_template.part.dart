part of 'app_page_templates.dart';

/// T5 dashboard frame. The screen supplies role-filtered cards.
class DashboardTemplate extends StatelessWidget {
  const DashboardTemplate({
    super.key,
    required this.titleKey,
    required this.cards,
    this.state = AppPageState.content,
    this.errorKey,
    this.emptyState,
  }) : body = null,
       subtitle = null,
       action = null;

  /// Natural-height dashboard with independently loaded sections. The frame
  /// owns the only scroll view. The existing fixed-card grid remains unchanged.
  const DashboardTemplate.sections({
    super.key,
    required this.titleKey,
    required Widget child,
    this.subtitle,
    this.action,
  }) : body = child,
       cards = const [],
       state = AppPageState.content,
       emptyState = null,
       errorKey = null;

  final Widget? body;
  final Widget? subtitle;
  final Widget? action;

  final AppKey titleKey;
  final List<Widget> cards;
  final AppPageState state;
  final AppKey? errorKey;
  final Widget? emptyState;

  @override
  Widget build(BuildContext context) {
    if (body case final content?) {
      return AppPageBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPageHeader(
              titleKey: titleKey,
              subtitle: subtitle,
              primaryAction: action,
            ),
            content,
          ],
        ),
      );
    }
    return Align(
      alignment: AlignmentDirectional.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: ScreenEngine.maxContentWidth(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPageHeader(titleKey: titleKey),
            state == AppPageState.error
                ? InlineBanner(
                    messageKey: errorKey ?? TemplateKeys.defaultError,
                    variant: InlineBannerVariant.error,
                  )
                : const SizedBox.shrink(),
            Expanded(
              child: switch (state) {
                AppPageState.loading => const AppSkeleton.card(),
                AppPageState.empty => _emptyState(),
                AppPageState.content || AppPageState.error =>
                  cards.isEmpty ? _emptyState() : _cardsGrid(context),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() =>
      emptyState ??
      AppEmptyState(
        icon: AppIcons.info,
        titleKey: TemplateKeys.emptyTitle,
        descriptionKey: TemplateKeys.emptyDescription,
      );

  Widget _cardsGrid(BuildContext context) => GridView.builder(
    padding: context.ui.padding.all(AppSpacing.md),
    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: context.ui.screen.isMobile
          ? AppComponentSize.dashboardMobileCardWidth.of(context)
          : context.ui.size.width(AppComponentSize.cardWidth),
      mainAxisExtent: context.ui.size.height(AppComponentSize.cardHeight),
      crossAxisSpacing: context.ui.spacing.md,
      mainAxisSpacing: context.ui.spacing.md,
    ),
    itemCount: cards.length,
    itemBuilder: (_, index) => cards[index],
  );
}
