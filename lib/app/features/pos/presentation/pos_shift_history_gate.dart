import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';

import 'routing/pos_routes.dart';

class PosShiftHistoryGate extends StatefulWidget {
  const PosShiftHistoryGate({
    super.key,
    required this.titleKey,
    required this.resource,
    required this.content,
  });

  final AppKey titleKey;
  final Object resource;
  final Widget Function(Key) content;

  @override
  State<PosShiftHistoryGate> createState() => _PosShiftHistoryGateState();
}

class _PosShiftHistoryGateState extends State<PosShiftHistoryGate> {
  Widget? _authorized;

  @override
  void didUpdateWidget(covariant PosShiftHistoryGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.resource != oldWidget.resource) _authorized = null;
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    builder: (context, state) {
      final scope = _PosHistoryScope.from(state);
      if (scope != null) {
        _authorized = widget.content(ValueKey((scope, widget.resource)));
      } else if (state.status != AccessStatus.loading) {
        _authorized = null;
      }
      return Scaffold(
        body: SafeArea(
          child: Visibility(
            visible: scope != null,
            maintainState: true,
            replacement: DetailPageTemplate(
              titleKey: widget.titleKey,
              sections: const [],
              state: state.status == AccessStatus.loading
                  ? AppPageState.loading
                  : AppPageState.error,
              errorKey: state.failure?.messageKey ?? ErrorKeys.permission,
              onRetry: state.status == AccessStatus.failure
                  ? context.read<AccessCubit>().retry
                  : null,
            ),
            child: _authorized ?? const SizedBox.shrink(),
          ),
        ),
      );
    },
  );
}

final class _PosHistoryScope extends Equatable {
  const _PosHistoryScope(this.user, this.branch, this.superAdmin, this.grants, this.branches);

  static _PosHistoryScope? from(AccessState state) {
    final snapshot = state.isReady ? state.snapshot : null;
    if (snapshot == null) return null;
    final grants = {
      for (final permission in PosRoutes.historyRead.value.split('|'))
        if (snapshot.permissions.any((grant) => grant.covers(Permission(permission))))
          permission,
    };
    if (grants.isEmpty) return null;
    return _PosHistoryScope(
      snapshot.userId,
      state.selectedBranchId,
      snapshot.isSuperAdmin,
      grants,
      {for (final branch in snapshot.viewableBranches) (branch.id, branch.canOperate)},
    );
  }

  final String user;
  final int? branch;
  final bool superAdmin;
  final Set<String> grants;
  final Set<(int, bool)> branches;

  @override
  List<Object?> get props => [user, branch, superAdmin, grants, branches];
}
