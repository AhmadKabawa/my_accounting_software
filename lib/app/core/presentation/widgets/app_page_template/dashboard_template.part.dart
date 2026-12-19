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
  });

  final AppKey titleKey;
  final List<Widget> cards;
  final AppPageState state;
  final AppKey? errorKey;
  final Widget? emptyState;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: ScreenEngine.maxContentWidth(context)),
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
