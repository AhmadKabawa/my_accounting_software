import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/print_templates/domain/print_template_query.dart';
import 'package:accounting_software/app/features/print_templates/presentation/cubit/print_templates_list_cubit.dart';
import 'package:accounting_software/app/features/print_templates/presentation/print_templates_list_config.dart';

class PrintTemplatesManagementScreen extends StatelessWidget {
  const PrintTemplatesManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    if (!access.state.isReady) {
      final loading = access.state.status == AccessStatus.loading ||
          access.state.status == AccessStatus.initial;
      return Scaffold(
        body: SafeArea(
          child: FormPageTemplate(
            titleKey: PrintTemplateKeys.templates,
            state: loading ? AppPageState.loading : AppPageState.content,
            child: Column(
              children: [
                const AppText(ErrorKeys.permission),
                AppButton(CommonKeys.retry, onPressed: access.retry),
              ],
            ),
          ),
        ),
      );
    }
    if (!access.can(Permissions.printTemplates.manage)) {
      return Scaffold(
        body: SafeArea(
          child: FormPageTemplate(
            titleKey: PrintTemplateKeys.templates,
            state: AppPageState.content,
            child: const AppText(ErrorKeys.permission),
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: CrudListScreen<
          StoredPrintTemplate,
          PrintTemplateQuery,
          PrintTemplatesListCubit,
          PagedMutationKind
        >(
          config: printTemplatesListConfig(
            () => sl<PrintTemplatesListCubit>(),
          ),
        ),
      ),
    );
  }
}
