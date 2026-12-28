import 'package:flutter/foundation.dart' show mapEquals;
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/inventory_models.dart';
import '../domain/damaged_stock_repository.dart';
import '../domain/damaged_stock.dart';
import 'damaged_cubit.dart';
import 'damaged_keys.dart';
import 'damaged_list_config.dart';

class DamagedPage extends StatefulWidget {
  const DamagedPage({
    super.key,
    required this.repository,
    required this.access,
    required this.messages,
    required this.query,
  });

  final DamagedStockRepository repository;
  final AccessCubit access;
  final FlashMessages messages;
  final DamagedQuery query;

  @override
  State<DamagedPage> createState() => _DamagedPageState();
}

class _DamagedPageState extends State<DamagedPage> {
  DamagedCubit? _list;
  Widget? _authorizedList;

  @override
  void didUpdateWidget(covariant DamagedPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query == widget.query) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final list = _list;
      if (!mounted || list == null || list.isClosed) return;
      final target = widget.query;
      if (!mapEquals(list.state.query.parameters, target.parameters)) {
        list.setQuery(target.change(pageSize: list.state.query.pageSize));
      }
    });
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: widget.access,
    builder: (context, state) {
      final scope = InventoryScope(state.isReady ? state.snapshot : null);
      if (scope.canRead) {
        _authorizedList = CrudListScreen<
          DamagedStock,
          DamagedQuery,
          DamagedCubit,
          PagedMutationKind
        >(
          key: ValueKey((scope, state.selectedBranchId, widget.repository, widget.access)),
          config: damagedListConfig(
            () => _list = DamagedCubit(
              widget.repository,
              widget.access,
              widget.messages,
              widget.query,
            ),
          ),
        );
      } else if (state.status != AccessStatus.loading) {
        _authorizedList = null;
      }
      return Visibility(
        visible: scope.canRead,
        maintainState: true,
        replacement: DetailPageTemplate(
          titleKey: DamagedKeys.title,
          sections: const [],
          state: state.status == AccessStatus.loading
              ? AppPageState.loading
              : AppPageState.error,
          errorKey: state.failure?.messageKey ?? ErrorKeys.permission,
          onRetry: state.status == AccessStatus.failure
              ? widget.access.retry
              : null,
        ),
        child: _authorizedList ?? const SizedBox.shrink(),
      );
    },
  );
}
