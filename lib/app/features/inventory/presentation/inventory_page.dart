import '../adjustments/presentation/warehouse_product_picker.dart';
import '../reorder_levels/domain/product_reorder_repository.dart';
import '../reorder_levels/presentation/product_reorder_keys.dart';
import '../reorder_levels/presentation/product_reorder_policy_screen.dart';
import 'package:accounting_software/app/features/purchasing/returns/presentation/routing/returns_routes.dart';
import '../adjustments/domain/stock_adjustment.dart';
import '../transfers/domain/stock_transfer.dart';
import '../transfers/presentation/transfer_keys.dart';
import '../adjustments/presentation/count_keys.dart';
import '../reorder_levels/presentation/reorder_keys.dart';
import '../reorder_levels/presentation/routing/reorder_routes.dart';
import '../reorder_levels/domain/reorder_level.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_collapsible/app_collapsible.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_pagination_bar.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/features/inventory/data/inventory_repository.dart';
import 'package:accounting_software/app/features/inventory/domain/inventory_models.dart';
import 'package:accounting_software/app/features/inventory/presentation/inventory_cubit.dart';
import 'package:accounting_software/app/features/inventory/presentation/inventory_keys.dart';
import 'package:accounting_software/app/features/inventory/presentation/routing/inventory_routes.dart';

part 'inventory_list_config.dart';
part 'sections/inventory_rows.dart';
part 'sections/inventory_counts.dart';
part 'sections/inventory_actions.dart';
part 'sections/inventory_product_balance.dart';
part 'sections/inventory_product_rows.dart';
part 'sections/inventory_product_variants.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({
    super.key,
    required this.repository,
    required this.access,
    required this.flashMessages,
    this.variant,
    this.warehouse,
    this.product,
  });
  final InventoryRepository repository;
  final AccessCubit access;
  final FlashMessages flashMessages;
  final int? variant;
  final int? warehouse, product;

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  _InventoryList? _authorizedList;

  @override
  void didUpdateWidget(covariant InventoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.access != oldWidget.access ||
        widget.repository != oldWidget.repository ||
        widget.variant != oldWidget.variant) {
      _authorizedList = null;
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: widget.access,
    builder: (context, state) {
      final scope = InventoryScope(state.isReady ? state.snapshot : null);
      if (scope.canRead) {
        _authorizedList = _InventoryList(
          key: ValueKey((
            scope,
            state.selectedBranchId,
            widget.variant,
            widget.warehouse,
            widget.product,
            widget.repository,
            widget.access,
          )),
          repository: widget.repository,
          access: widget.access,
          flashMessages: widget.flashMessages,
          variant: widget.variant,
          warehouse: widget.warehouse,
          product: widget.product,
          scope: scope,
        );
      } else if (state.status != AccessStatus.loading) {
        _authorizedList = null;
      }
      return Visibility(
        visible: scope.canRead,
        maintainState: true,
        replacement: DetailPageTemplate(
          titleKey: widget.variant == null ? InventoryKeys.title : InventoryKeys.history,
          sections: const [],
          state:
              state.status == AccessStatus.loading ||
                  state.status == AccessStatus.initial
              ? AppPageState.loading
              : AppPageState.error,
          errorKey: ErrorKeys.permission,
          onRetry: widget.access.retry,
        ),
        child: _authorizedList ?? const SizedBox.shrink(),
      );
    },
  );
}

class _InventoryList extends StatefulWidget {
  const _InventoryList({
    super.key,
    required this.repository,
    required this.access,
    required this.flashMessages,
    required this.scope,
    this.variant,
    this.warehouse,
    this.product,
  });
  final InventoryRepository repository;
  final AccessCubit access;
  final FlashMessages flashMessages;
  final InventoryScope scope;
  final int? variant;
  final int? warehouse, product;
  @override
  State<_InventoryList> createState() => _InventoryListState();
}

class _InventoryListState extends State<_InventoryList> {
  late Future<Either<Failure, StockLookups>> _options = _loadOptions();

  Future<Either<Failure, StockLookups>> _loadOptions() => widget.repository
      .lookups(widget.scope, variant: widget.variant);

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<Either<Failure, StockLookups>>(
        future: _options,
        builder: (context, snapshot) {
          final result = snapshot.data;
          final title = widget.variant == null
              ? InventoryKeys.title
              : InventoryKeys.history;
          Widget status(AppPageState state, [AppKey? error]) =>
              DetailPageTemplate(
                titleKey: title,
                sections: const [],
                state: state,
                errorKey: error,
                onRetry: () => setState(() => _options = _loadOptions()),
              );
          if (result == null)
            return status(
              snapshot.hasError ? AppPageState.error : AppPageState.loading,
              CommonKeys.unknownError,
            );
          return result.fold(
            (e) => status(AppPageState.error, e.messageKey),
            (options) => BlocProvider.value(
              value: widget.access,
              child: CrudListScreen(
                config: inventoryConfig(
                  () => InventoryCubit(
                    widget.repository,
                    widget.access,
                    options,
                    widget.flashMessages,
                    variant: widget.variant,
                    warehouse: widget.warehouse,
                    product: widget.product,
                  ),
                  options,
                  widget.variant,
                ),
              ),
            ),
          );
        },
      );
}
