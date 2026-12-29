import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../domain/accounting_failure_keys.dart';
import 'accounting_cubit.dart';
import 'account_editor.dart';
import 'chart_section.dart';
import 'mapping_section.dart';
import 'localization/accounting_keys.dart';
import 'routing/accounting_routes.dart';

class AccountingScreen extends StatelessWidget {
  const AccountingScreen({
    super.key,
    required this.mapping,
    required this.query,
    required this.createCubit,
  });

  final bool mapping;
  final Map<String, String> query;
  final AccountingCubit Function() createCubit;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => createCubit()..load(),
    child: BlocListener<AccessCubit, AccessState>(
      listener: (context, _) => context.read<AccountingCubit>().accessChanged(),
      child: BlocBuilder<AccountingCubit, AccountingState>(
        builder: (context, state) {
          final cubit = context.read<AccountingCubit>();
          final access = context.watch<AccessCubit>().state;
          return AppPageBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppPageHeader(
                  titleKey: AccountingKeys.title,
                  breadcrumb: AppBreadcrumb(items: [
                    AppBreadcrumbItem(label: NavKeys.finance, onTap: () => context.go('/finance')),
                    const AppBreadcrumbItem(label: AccountingKeys.title),
                  ]),
                  primaryAction: !mapping && cubit.canManage
                      ? AppButton(
                          AccountingKeys.add,
                          icon: AppIcons.add,
                          onPressed: state is AccountingReady && state.snapshot.accountsFailure == null && state.snapshot.mappingsFailure == null
                              ? () => showAccountEditor(context, cubit, state.snapshot)
                              : null,
                        )
                      : null,
                ),
                AppTabs(
                  selectedIndex: mapping ? 1 : 0,
                  tabs: const [
                    AppTab.selector(label: AccountingKeys.chart),
                    AppTab.selector(label: AccountingKeys.mapping),
                  ],
                  onChanged: (index) => context.go(
                    index == 0 ? AccountingRoutes.chart.path : AccountingRoutes.mapping.path,
                  ),
                ),
                context.ui.spacing.gap(AppSpacing.md),
                Visibility(
                  visible: cubit.canRead,
                  maintainState: true,
                  replacement: access.status == AccessStatus.loading
                      ? const AppSkeleton.card()
                      : const InlineBanner(
                          messageKey: AccountingFailureKeys.forbidden,
                          variant: InlineBannerVariant.error,
                        ),
                  child: switch (state) {
                    AccountingLoading() => const AppSkeleton.card(),
                    AccountingDenied() => const InlineBanner(
                      messageKey: AccountingFailureKeys.forbidden,
                      variant: InlineBannerVariant.error,
                    ),
                    AccountingFailed(:final failure) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InlineBanner(messageKey: failure.messageKey, variant: InlineBannerVariant.error),
                        AppButton(AccountingKeys.retry, onPressed: cubit.load),
                      ],
                    ),
                    AccountingReady(:final snapshot, :final retryingDisplay) => mapping
                        ? MappingSection(snapshot: snapshot, cubit: cubit, query: query)
                        : ChartSection(snapshot: snapshot, cubit: cubit, query: query,
                            retryingDisplay: retryingDisplay),
                  },
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
