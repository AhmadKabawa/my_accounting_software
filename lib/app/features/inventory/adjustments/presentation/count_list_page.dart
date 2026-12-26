import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';

import '../../presentation/routing/inventory_routes.dart';
import '../domain/count_query.dart';
import '../domain/stock_adjustment.dart';
import '../data/count_repository.dart';
import 'count_filters.dart';
import 'count_keys.dart';
import 'count_list_cubit.dart';

part 'count_list_config.dart';

typedef CountSlot =
    CrudSlotContext<StockAdjustment, CountQuery, CountListCubit>;

class CountListPage extends StatelessWidget {
  const CountListPage({
    super.key,
    required this.repository,
    required this.access,
    required this.messages,
  });
  final CountRepository repository;
  final AccessCubit access;
  final FlashMessages messages;
  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (_, state) {
      final scope = CountScope(state.isReady ? state.snapshot : null);
      if (!scope.canRead)
        return DetailPageTemplate(
          titleKey: CountKeys.title,
          sections: const [],
          state: state.isReady ? AppPageState.error : AppPageState.loading,
          errorKey: ErrorKeys.permission,
          onRetry: access.retry,
        );
      return BlocProvider.value(
        key: ValueKey(state.snapshot),
        value: access,
        child:
            CrudListScreen<
              StockAdjustment,
              CountQuery,
              CountListCubit,
              PagedMutationKind
            >(
              config: countListConfig(
                () => CountListCubit(repository, access, messages),
              ),
            ),
      );
    },
  );
}

AppBreadcrumb countBreadcrumb(BuildContext context, {bool detail = false}) =>
    AppBreadcrumb(
      items: [
        AppBreadcrumbItem(
          label: CountKeys.title,
          onTap: detail
              ? () => context.go(InventoryRoutes.adjustments.path)
              : null,
        ),
        if (detail) const AppBreadcrumbItem(label: CountKeys.detail),
      ],
    );

Widget countStatus(StockAdjustment a) => Wrap(
  children: [
    AppBadge(
      label: CountKeys.statusKey(a.status),
      tone: switch (a.status) {
        'POSTED' => AppBadgeTone.success,
        'REVERSED' => AppBadgeTone.info,
        _ => AppBadgeTone.neutral,
      },
    ),
    if (a.reversalOf != null)
      const AppBadge(label: CountKeys.reversal, tone: AppBadgeTone.info),
  ],
);
