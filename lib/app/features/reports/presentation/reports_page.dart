import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/reports/domain/report_query.dart';
import 'package:accounting_software/app/features/reports/domain/report_row.dart';
import 'package:accounting_software/app/features/reports/domain/report_scope.dart';
import 'package:accounting_software/app/features/reports/presentation/localization/report_keys.dart';
import 'package:accounting_software/app/features/reports/presentation/reports_cubit.dart';
import 'package:accounting_software/app/features/reports/presentation/reports_list_config.dart';

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key, required this.access, required this.createCubit});
  final AccessCubit access;
  final ReportsCubit Function(ReportScope scope, int? selectedBranch) createCubit;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    // AccessStatusGate hides the shell during refresh. Preserve equivalent ready
    // scope; replace the engine when the user, branch, or permission changes.
    buildWhen: (_, current) => current.isReady || current.status == AccessStatus.initial,
    builder: (context, state) {
      if (!state.isReady) {
        return BlocBuilder<AccessCubit, AccessState>(
          bloc: access, builder: (_, current) => _accessStatus(current),
        );
      }
      final scope = ReportScope(state.snapshot!);
      if (!scope.canRead) return _status(ReportKeys.denied);
      return BlocProvider.value(
        value: access,
        child: BlocBuilder<AccessCubit, AccessState>(
          builder: (context, current) {
            final visible = current.isReady && current.snapshot == scope.snapshot &&
                current.selectedBranchId == state.selectedBranchId;
            return Stack(
            fit: StackFit.expand,
            children: [
              Offstage(
                offstage: !visible,
                child: ExcludeSemantics(
                  excluding: !visible,
                  child: IgnorePointer(
                    ignoring: !visible,
                    child: CrudListScreen<ReportRow, ReportQuery, ReportsCubit, PagedMutationKind>(
                      key: ValueKey((scope.snapshot, state.selectedBranchId)),
                      config: reportsListConfig(() => createCubit(scope, state.selectedBranchId)),
                    ),
                  ),
                ),
              ),
              if (!visible) _accessStatus(current),
            ],
          );
          },
        ),
      );
    },
  );

  Widget _accessStatus(AccessState state) => state.status == AccessStatus.failure
      ? _status(ReportKeys.accessFailed, retry: access.retry)
      : _status(ReportKeys.loadingAccess);

  Widget _status(ReportKeys status, {VoidCallback? retry}) => AppPageBody(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppPageHeader(titleKey: ReportKeys.title),
        AppText(status),
        if (retry != null) AppButton(CommonKeys.retry, onPressed: retry),
      ],
    ),
  );
}
