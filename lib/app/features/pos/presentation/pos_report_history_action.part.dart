part of 'pos_shift_history_detail_page.dart';

extension _ReportHistoryAction on _ShiftDetailBodyState {
  /// The existing detail read is the authority for print authorization. Do not
  /// use a cached open snapshot after a permission/status/branch change.
  Widget? _reportAction(BuildContext context, PosShiftHistoryDetail result) {
    final session = result.session;
    final live = result.live;
    final closed = result.closed;
    final access = context.read<AccessCubit>();
    final initial = access.state;
    const privileged = Permission('pos.manage|accounting.post');

    bool canPrint() {
      if (!mounted || !context.mounted || !identical(access.state, initial) ||
          !initial.isReady) return false;
      final permissions = initial.snapshot!.permissions;
      if (!permissions.any((p) => p.covers(PosRoutes.historyRead)) ||
          !initial.snapshot!.branches.any(
            (branch) => branch.id == session.branch && branch.canView,
          )) return false;
      if (closed != null) return session.status == 'CLOSED';
      return session.isOpen && session.canViewBalances && live != null &&
          permissions.any((p) => p.covers(privileged));
    }
    if (!canPrint()) return null;

    String label(PosKeys key) => key.tr(context: context);
    String date(DateTime value) => AppDateFormatter.format(
      value,
      localizations: MaterialLocalizations.of(context),
    );
    return PosReportPrintActions(
      key: ObjectKey(result),
      canPrint: canPrint,
      compose: (width) => closed != null
          ? composePosZReport(
              widthMm: width,
              sessionId: session.id,
              detail: closed,
              label: label,
              date: date,
            )
          : composePosXReport(
              widthMm: width,
              session: session,
              balances: live!,
              label: label,
              date: date,
            ),
      send: (document) async {
        // Re-run the same authorized read before sending/retrying; the
        // displayed snapshot (including its as-of time) remains immutable.
        final fresh = await _load();
        if (!canPrint() ||
            fresh.session.id != session.id ||
            fresh.session.branch != session.branch ||
            fresh.session.status != session.status ||
            (closed != null ? fresh.closed == null :
              fresh.live == null || !fresh.session.canViewBalances)) {
          throw const PermissionFailure();
        }
        final send = widget.sendReport;
        return send == null
            ? sl<PrintDocumentService>().print(document)
            : send(document);
      },
    );
  }
}
