import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/return_repository.dart';
import '../../domain/purchase_return.dart';
import '../../domain/return_access.dart';
import '../../domain/return_query.dart';
import '../localization/return_keys.dart';
import '../return_list_config.dart';
import '../return_list_cubit.dart';

class ReturnListPage extends StatelessWidget {
  const ReturnListPage({
    super.key,
    required this.repository,
    required this.access,
    required this.messages,
    required this.query,
  });
  final ReturnRepository repository;
  final AccessCubit access;
  final FlashMessages messages;
  final ReturnQuery query;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (_, state) {
      final scope = ReturnAccess(state.isReady ? state.snapshot : null);
      if (!scope.can(ReturnAccess.read)) {
        return DetailPageTemplate(
          titleKey: ReturnKeys.title,
          sections: const [],
          state: state.status == AccessStatus.loading
              ? AppPageState.loading
              : AppPageState.error,
          errorKey: state.failure?.messageKey ?? ErrorKeys.permission,
          onRetry: state.status == AccessStatus.failure ? access.retry : null,
        );
      }
      return CrudListScreen<
        PurchaseReturn,
        ReturnQuery,
        ReturnListCubit,
        PagedMutationKind
      >(
        key: ValueKey((state.snapshot, query)),
        config: returnListConfig(
          () => ReturnListCubit(repository, access, messages, query),
          showAdd: scope.canWrite,
        ),
      );
    },
  );
}
