import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/org/employees/domain/employee_access.dart';
import 'package:accounting_software/app/features/org/employees/data/employees_repository.dart';
import 'package:accounting_software/app/features/org/employees/presentation/employee_keys.dart';
import 'package:accounting_software/app/features/org/employees/presentation/employees_cubit.dart';
import 'package:accounting_software/app/features/org/employees/presentation/employees_list_config.dart';

class EmployeesPage extends StatelessWidget {
  const EmployeesPage({
    super.key,
    required this.repository,
    required this.access,
  });
  final EmployeesRepository repository;
  final AccessCubit access;
  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (context, state) {
      if (!state.isReady || !access.can(EmployeeAccess.read)) {
        return DetailPageTemplate(
          titleKey: EmployeeKeys.title,
          sections: const [],
          state:
              state.status == AccessStatus.loading ||
                  state.status == AccessStatus.initial
              ? AppPageState.loading
              : AppPageState.error,
          errorKey: ErrorKeys.permission,
          onRetry: access.retry,
        );
      }
      final canAdd =
          EmployeeAccess.canManage(access) &&
          (state.snapshot?.branches.any((b) => b.canView && b.canOperate) ??
              false);
      return BlocProvider.value(
        value: access,
        child: CrudListScreen(
          key: ValueKey(state),
          config: employeesListConfig(
            () => EmployeesCubit(repository, access, sl<FlashMessages>()),
            canAdd: canAdd,
          ),
        ),
      );
    },
  );
}
