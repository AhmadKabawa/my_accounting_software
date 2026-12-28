import 'package:flutter/foundation.dart' show mapEquals;
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/purchase_return_repository.dart';
import '../../domain/purchase_return.dart';
import '../../domain/return_access.dart';
import '../../domain/return_query.dart';
import '../localization/return_keys.dart';
import '../return_list_config.dart';
import '../return_list_cubit.dart';

class ReturnListPage extends StatefulWidget {
  const ReturnListPage({
    super.key,
    required this.repository,
    required this.access,
    required this.messages,
    required this.query,
  });
  final PurchaseReturnRepository repository;
  final AccessCubit access;
  final FlashMessages messages;
  final ReturnQuery query;

  @override
  State<ReturnListPage> createState() => _ReturnListPageState();
}

class _ReturnListPageState extends State<ReturnListPage> {
  ReturnListCubit? _list;
  Widget? _authorizedList;

  @override
  void didUpdateWidget(covariant ReturnListPage oldWidget) {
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
    builder: (_, state) {
      final scope = ReturnAccess(state.isReady ? state.snapshot : null);
      final allowed = scope.can(ReturnAccess.read);
      if (allowed) {
        _authorizedList = CrudListScreen<
          PurchaseReturn,
          ReturnQuery,
          ReturnListCubit,
          PagedMutationKind
        >(
          key: ValueKey((scope.scopeKey(state.selectedBranchId), widget.repository, widget.access)),
          config: returnListConfig(
            () => _list = ReturnListCubit(
              widget.repository,
              widget.access,
              widget.messages,
              widget.query,
            ),
            showAdd: scope.canWrite,
          ),
        );
      } else if (state.status != AccessStatus.loading) {
        _authorizedList = null;
      }
      return Visibility(
        visible: allowed,
        maintainState: true,
        replacement: DetailPageTemplate(
          titleKey: ReturnKeys.title,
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
