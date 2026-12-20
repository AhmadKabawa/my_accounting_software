part of 'app_page_templates.dart';

/// The page-level failure: the banner plus a retry action.
class _PageError extends StatelessWidget {
  const _PageError({required this.messageKey, this.onRetry});

  final AppKey messageKey;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      InlineBanner(messageKey: messageKey, variant: InlineBannerVariant.error),
      if (onRetry != null)
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: AppButton(
            CatalogUiKeys.retry,
            variant: AppButtonVariant.text,
            onPressed: onRetry,
          ),
        ),
    ],
  );
}
