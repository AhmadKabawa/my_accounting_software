import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';

class FinanceAccessPage extends StatelessWidget {
  const FinanceAccessPage({super.key, required this.titleKey, required this.access});
  final AppKey titleKey;
  final AccessCubit access;

  @override
  Widget build(BuildContext context) => FinanceStatusPage(
    titleKey: titleKey,
    loading: access.state.status == AccessStatus.initial ||
        access.state.status == AccessStatus.loading,
    messageKey: ErrorKeys.permission,
    onRetry: access.retry,
  );
}

class FinanceStatusPage extends StatelessWidget {
  const FinanceStatusPage({super.key, required this.titleKey,
    this.loading = false, this.messageKey = ErrorKeys.unknown,
    this.onRetry, this.onBack, this.backLabel, this.breadcrumb});
  final AppKey titleKey;
  final bool loading;
  final AppKey messageKey;
  final VoidCallback? onRetry;
  final VoidCallback? onBack;
  final AppKey? backLabel;
  final Widget? breadcrumb;

  @override
  Widget build(BuildContext context) => FormPageTemplate(
    titleKey: titleKey,
    state: loading ? AppPageState.loading : AppPageState.content,
    child: FormSection(children: [
      if (breadcrumb != null) breadcrumb!,
      AppEmptyState(
        icon: AppIcons.info,
        titleKey: titleKey,
        descriptionKey: messageKey,
        action: onRetry == null ? null : AppButton(CommonKeys.retry, onPressed: onRetry),
      ),
      if (onBack != null && backLabel != null)
        AppButton(backLabel!, onPressed: onBack),
    ]),
  );
}
