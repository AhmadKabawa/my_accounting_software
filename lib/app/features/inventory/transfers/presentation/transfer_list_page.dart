import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';

import '../../presentation/routing/inventory_routes.dart';
import '../data/transfer_repository.dart';
import '../domain/stock_transfer.dart';
import '../domain/transfer_failures.dart';
import '../domain/transfer_query.dart';
import 'transfer_filters.dart';
import 'transfer_keys.dart';
import 'transfer_list_cubit.dart';

part 'transfer_list_config.dart';

typedef TransferSlot = CrudSlotContext<StockTransfer, TransferQuery, TransferListCubit>;

class TransferListPage extends StatelessWidget {
  const TransferListPage({
    super.key,
    required this.repository,
    required this.access,
    required this.messages,
    required this.query,
  });
  final TransferRepository repository;
  final AccessCubit access;
  final FlashMessages messages;
  final TransferQuery query;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (_, state) {
      final scope = TransferScope(state.isReady ? state.snapshot : null);
      if (!scope.canRead) {
        return DetailPageTemplate(
          titleKey: TransferKeys.title,
          sections: const [],
          state: state.isReady ? AppPageState.error : AppPageState.loading,
          errorKey: ErrorKeys.permission,
          onRetry: access.retry,
        );
      }
      return BlocProvider.value(
        key: ValueKey((state.snapshot, query)),
        value: access,
        child: CrudListScreen<StockTransfer, TransferQuery, TransferListCubit, PagedMutationKind>(
          config: transferListConfig(() => TransferListCubit(repository, access, messages, query)),
        ),
      );
    },
  );
}

AppBreadcrumb transferBreadcrumb(BuildContext context, {bool detail = false}) =>
    AppBreadcrumb(items: [
      AppBreadcrumbItem(
        label: TransferKeys.title,
        onTap: detail ? () => context.go(InventoryRoutes.transfers.path) : null,
      ),
      if (detail) const AppBreadcrumbItem(label: TransferKeys.detail),
    ]);

Widget transferStatus(TransferStatus status) => AppBadge(
  label: TransferKeys.forStatus(status),
  tone: switch (status) {
    TransferStatus.received => AppBadgeTone.success,
    TransferStatus.approved || TransferStatus.inTransit => AppBadgeTone.info,
    _ => AppBadgeTone.neutral,
  },
);

Widget transferValue(Object? value) => value == null
    ? const AppText(TransferKeys.unavailable)
    : AppText.raw(value.toString());
