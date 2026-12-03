import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';

class ProductDetailsLoadingView extends StatelessWidget {
  const ProductDetailsLoadingView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: context.ui.padding.all(AppSpacing.lg),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppSkeleton.line(),
              context.ui.spacing.gap(AppSpacing.md, axis: Axis.vertical),
              const AppSkeleton.block(),
              context.ui.spacing.gap(AppSpacing.md, axis: Axis.vertical),
              const AppSkeleton.block(),
              context.ui.spacing.gap(AppSpacing.md, axis: Axis.vertical),
              const AppSkeleton.block(),
            ],
          ),
        ),
      ),
    ),
  );
}

class ProductDetailsFailureView extends StatelessWidget {
  const ProductDetailsFailureView({
    super.key,
    this.failure,
    required this.onRetry,
    required this.onBack,
  });

  final Failure? failure;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final isNotFound = failure is NotFoundFailure;
    final isForbidden =
        failure is PermissionFailure || failure?.statusCode == 403;
    final AppKey title;
    final AppKey description;
    final AppKey action;
    final VoidCallback callback;

    if (isNotFound) {
      title = ProductDetailsShellKeys.notFoundTitle;
      description = ProductDetailsShellKeys.notFoundDescription;
      action = ProductDetailsShellKeys.backToProducts;
      callback = onBack;
    } else if (isForbidden) {
      title = ProductDetailsShellKeys.permissionTitle;
      description = ProductDetailsShellKeys.permissionDescription;
      action = ProductDetailsShellKeys.backToProducts;
      callback = onBack;
    } else {
      title = ProductDetailsShellKeys.loadErrorTitle;
      description = ProductDetailsShellKeys.loadErrorDescription;
      action = ProductDetailsShellKeys.retry;
      callback = onRetry;
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: AppEmptyState(
            icon: AppIcons.info,
            titleKey: title,
            descriptionKey: description,
            action: AppButton(action, onPressed: callback),
          ),
        ),
      ),
    );
  }
}
