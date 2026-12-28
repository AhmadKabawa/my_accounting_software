import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/inventory_models.dart';
import '../data/damaged_repository.dart';
import '../domain/damaged_stock.dart';
import 'damaged_cubit.dart';
import 'damaged_keys.dart';
import 'damaged_list_config.dart';

class DamagedPage extends StatelessWidget {
  const DamagedPage({
    super.key,
    required this.repository,
    required this.access,
    required this.messages,
    required this.query,
  });

  final DamagedRepository repository;
  final AccessCubit access;
  final FlashMessages messages;
  final DamagedQuery query;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (context, state) {
      final scope = InventoryScope(state.isReady ? state.snapshot : null);
      if (!scope.canRead) {
        return DetailPageTemplate(
          titleKey: DamagedKeys.title,
          sections: const [],
          state: state.status == AccessStatus.loading
              ? AppPageState.loading
              : AppPageState.error,
          errorKey: state.failure?.messageKey ?? ErrorKeys.permission,
          onRetry: state.status == AccessStatus.failure ? access.retry : null,
        );
      }
      return CrudListScreen<
        DamagedStock,
        DamagedQuery,
        DamagedCubit,
        PagedMutationKind
      >(
        key: ValueKey((state.snapshot, query)),
        config: damagedListConfig(
          () => DamagedCubit(repository, access, messages, query),
        ),
      );
    },
  );
}
