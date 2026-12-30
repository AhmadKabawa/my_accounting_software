import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import '../domain/audit.dart';
import '../domain/audit_query.dart';
import './audit_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import './audit_list_config.dart';
import './audit_list_cubit.dart';

class AuditListPage extends StatelessWidget {
  const AuditListPage({
    super.key,
    required this.repository,
    required this.messages,
  });
  final AuditRepository repository;
  final FlashMessages messages;
  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    final state = access.state;
    if (!state.isReady || !access.can(Permissions.audit.view)) {
      return DetailPageTemplate(
        titleKey: AuditKeys.title,
        sections: const [],
        state: state.status == AccessStatus.loading
            ? AppPageState.loading
            : AppPageState.error,
        errorKey: state.failure?.messageKey ?? ErrorKeys.permission,
        onRetry: access.retry,
      );
    }
    return CrudListScreen<
      AuditRecord,
      AuditQuery,
      AuditListCubit,
      PagedMutationKind
    >(
      key: ValueKey((state.snapshot?.userId, state.selectedBranchId)),
      config: auditListConfig(
        () => AuditListCubit(repository, access, messages),
      ),
    );
  }
}
