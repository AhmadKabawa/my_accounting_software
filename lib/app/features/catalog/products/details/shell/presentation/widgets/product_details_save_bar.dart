import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_formatter.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';

class ProductDetailsSaveBar extends StatefulWidget {
  const ProductDetailsSaveBar({
    super.key,
    required this.coordinator,
    required this.readOnly,
    required this.onSave,
    required this.onDiscard,
    required this.onReloadConflict,
    required this.onNavigateToIssue,
  });

  final ProductDraftCoordinatorCubit coordinator;
  final bool readOnly;
  final VoidCallback onSave;
  final VoidCallback onDiscard;
  final Future<AppKey?> Function() onReloadConflict;
  final ValueChanged<ProductSectionKey> onNavigateToIssue;

  @override
  State<ProductDetailsSaveBar> createState() => _ProductDetailsSaveBarState();
}

class _ProductDetailsSaveBarState extends State<ProductDetailsSaveBar> {
  bool _dialogOpen = false;

  Future<void> _discard(ProductDraftCoordinatorState state) async {
    if (_dialogOpen || state.status == SaveStatus.saving) return;
    _dialogOpen = true;
    try {
      final confirmed = await showConfirmDialog(
        context,
        titleKey: ProductDetailsShellKeys.discardTitle,
        messageKey: ProductDetailsShellKeys.discardMessage,
        severity: ConfirmDialogSeverity.warning,
        confirmLabelKey: ProductDetailsShellKeys.discardChanges,
      );
      if (confirmed && mounted) widget.onDiscard();
    } finally {
      _dialogOpen = false;
    }
  }

  Future<void> _reloadConflict() async {
    if (_dialogOpen) return;
    _dialogOpen = true;
    try {
      await showConfirmDialog(
        context,
        titleKey: ProductDetailsShellKeys.conflictTitle,
        messageKey: ProductDetailsShellKeys.conflictMessage,
        severity: ConfirmDialogSeverity.warning,
        confirmLabelKey: ProductDetailsShellKeys.reloadAndDiscard,
        onConfirm: widget.onReloadConflict,
      );
    } finally {
      _dialogOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.readOnly) return const SizedBox.shrink();

    return BlocListener<
      ProductDraftCoordinatorCubit,
      ProductDraftCoordinatorState
    >(
      bloc: widget.coordinator,
      listenWhen: (previous, current) =>
          previous.status != SaveStatus.saved &&
          current.status == SaveStatus.saved &&
          current.dirtyCount == 0,
      listener: (context, state) => MessageViewWidgets.showMessage(
        context,
        messageKey: ProductDetailsShellKeys.saved,
        type: MessageType.success,
      ),
      child: BlocBuilder<ProductDraftCoordinatorCubit, ProductDraftCoordinatorState>(
        bloc: widget.coordinator,
        builder: (context, state) {
          final issue = state.issues.isEmpty ? null : state.issues.first;
          final hasDirtyChanges = state.dirtyCount > 0;
          final show =
              hasDirtyChanges ||
              state.status == SaveStatus.conflict ||
              state.status == SaveStatus.error ||
              issue != null;
          if (!show) return const SizedBox.shrink();

          final statusKey = switch (state.status) {
            SaveStatus.saving => ProductDetailsShellKeys.saving,
            SaveStatus.saved =>
              hasDirtyChanges
                  ? ProductDetailsShellKeys.unsavedChanges
                  : ProductDetailsShellKeys.saved,
            SaveStatus.conflict => ProductDetailsShellKeys.conflict,
            SaveStatus.error => ProductDetailsShellKeys.saveFailed,
            SaveStatus.idle => ProductDetailsShellKeys.unsavedChanges,
          };
          final updatedAt = state.updatedAt;
          final localizations = MaterialLocalizations.of(context);
          final lastSavedText = updatedAt == null
              ? null
              : AppDateFormatter.format(
                  updatedAt,
                  localizations: localizations,
                );
          final canSave =
              hasDirtyChanges &&
              state.status != SaveStatus.saving &&
              state.status != SaveStatus.conflict;

          return SafeArea(
            top: false,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: context.ui.theme.colors.surface,
                border: Border(
                  top: BorderSide(
                    color: context.ui.theme.colors.outlineVariant,
                  ),
                ),
              ),
              child: Padding(
                padding: context.ui.padding.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (issue != null) ...[
                      InlineBanner(
                        messageKey: issue.messageKey,
                        variant: InlineBannerVariant.error,
                      ),
                      context.ui.spacing.gap(
                        AppSpacing.sm,
                        axis: Axis.vertical,
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: AppButton(
                          ProductDetailsShellKeys.goToSection,
                          variant: AppButtonVariant.secondary,
                          onPressed: () =>
                              widget.onNavigateToIssue(issue.sectionKey),
                        ),
                      ),
                    ] else if (state.failure != null) ...[
                      InlineBanner(
                        messageKey: state.failure!.messageKey,
                        variant: InlineBannerVariant.error,
                      ),
                      context.ui.spacing.gap(
                        AppSpacing.sm,
                        axis: Axis.vertical,
                      ),
                    ],
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      runSpacing: context.ui.spacing.sm,
                      spacing: context.ui.spacing.sm,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppText(statusKey, type: AppTextType.labelLarge),
                            if (hasDirtyChanges)
                              AppText.raw(
                                '${ProductDetailsShellKeys.pendingChanges.tr(context: context)}: ${state.dirtyCount}',
                                type: AppTextType.bodySmall,
                              ),
                            if (updatedAt != null)
                              AppText.raw(
                                '${ProductDetailsShellKeys.lastSaved.tr(context: context)}: $lastSavedText',
                                type: AppTextType.bodySmall,
                              ),
                          ],
                        ),
                        Wrap(
                          spacing: context.ui.spacing.sm,
                          runSpacing: context.ui.spacing.sm,
                          children: [
                            if (state.status == SaveStatus.conflict)
                              AppButton(
                                ProductDetailsShellKeys.reloadAndDiscard,
                                variant: AppButtonVariant.secondary,
                                onPressed: _dialogOpen ? null : _reloadConflict,
                              )
                            else ...[
                              AppButton(
                                ProductDetailsShellKeys.discardChanges,
                                variant: AppButtonVariant.secondary,
                                onPressed:
                                    hasDirtyChanges &&
                                        state.status != SaveStatus.saving
                                    ? () => _discard(state)
                                    : null,
                              ),
                              if (hasDirtyChanges)
                                AppButton(
                                  CommonKeys.save,
                                  onPressed: canSave ? widget.onSave : null,
                                  isLoading: state.status == SaveStatus.saving,
                                ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
