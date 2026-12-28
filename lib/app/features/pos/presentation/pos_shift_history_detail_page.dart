import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_formatter.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_detail_fields.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_routes.dart';
import '../data/pos_repository.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import '../domain/pos_shift_history.dart';
import 'pos_shift_history_page.dart';
import 'pos_report_document.dart';
import 'pos_report_print_actions.dart';
import 'pos_widgets.dart';
import 'routing/pos_routes.dart';

part 'pos_shift_history_detail_sections.part.dart';
part 'pos_report_history_action.part.dart';

typedef _ShiftDetail = ({
  PosShiftHistoryRecord session,
  PosClosedShiftDetail? closed,
  PosJson? live,
});

class PosShiftHistoryDetailPage extends StatelessWidget {
  const PosShiftHistoryDetailPage({
    super.key,
    required this.session,
    required this.repository,
    this.sendReport,
  });
  final int? session;
  final PosRepository repository;
  final Future<PrintDocumentOutcome> Function(ComposedDocument)? sendReport;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    builder: (context, access) => Scaffold(
      body: SafeArea(
        child: _ShiftDetailBody(
          key: ValueKey((access, session)),
          session: session,
          repository: repository,
          sendReport: sendReport,
        ),
      ),
    ),
  );
}

class _ShiftDetailBody extends StatefulWidget {
  const _ShiftDetailBody({
    super.key,
    required this.session,
    required this.repository,
    this.sendReport,
  });
  final int? session;
  final PosRepository repository;
  final Future<PrintDocumentOutcome> Function(ComposedDocument)? sendReport;

  @override
  State<_ShiftDetailBody> createState() => _ShiftDetailBodyState();
}

class _ShiftDetailBodyState extends State<_ShiftDetailBody> {
  late Future<_ShiftDetail> _data = _load();

  Future<_ShiftDetail> _load() async {
    final id = widget.session;
    if (id == null || id <= 0) throw const NotFoundFailure();
    final metadata = await widget.repository.rpc('pos_shift_history_entry', {
      'p_session': id,
    });
    if (metadata.isEmpty) throw const NotFoundFailure();
    final session = PosShiftHistoryRecord.fromJson(metadata);
    if (session.id != id) throw const ServerFailure();
    if (!session.isOpen) {
      final payload = await widget.repository.rpc('pos_closed_shift_detail', {
        'p_session': id,
      });
      final detail = PosClosedShiftDetail.fromJson(payload);
      if (detail.session.id != id || detail.session.isOpen)
        throw const ServerFailure();
      return (session: detail.session, closed: detail, live: null);
    }

    PosJson? live;
    if (session.canViewBalances) {
      final payload = await widget.repository.rpc('pos_shift_balances', {
        'p_session': id,
      });
      if (payload['session_id'] != id) throw const ServerFailure();
      live = payload;
    }
    return (session: session, closed: null, live: live);
  }



  @override
  Widget build(BuildContext context) {
    final breadcrumb = AppBreadcrumb(
      items: [
        AppBreadcrumbItem(
          label: PosKeys.shiftHistory,
          onTap: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(PosRoutes.history.path);
            }
          },
        ),
        const AppBreadcrumbItem(label: PosKeys.shiftHistoryDetail),
      ],
    );
    return FutureBuilder<_ShiftDetail>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return DetailPageTemplate(
            titleKey: PosKeys.shiftHistoryDetail,
            sections: const [],
            breadcrumb: breadcrumb,
            state: AppPageState.loading,
          );
        }
        if (snapshot.hasError) {
          final error = snapshot.error;
          return DetailPageTemplate(
            titleKey: PosKeys.shiftHistoryDetail,
            sections: const [],
            breadcrumb: breadcrumb,
            state: AppPageState.error,
            errorKey: error is NotFoundFailure
                ? PosKeys.noMatchingShifts
                : error is Failure
                ? error.messageKey
                : PosKeys.error,
            onRetry: error is NotFoundFailure || error is PermissionFailure
                ? null
                : () => setState(() => _data = _load()),
          );
        }
        final result = snapshot.requireData;
        final session = result.session;
        final closed = result.closed;
        final live = result.live;
        final liveLines = live == null ? null : posRows(live['lines']);
        final report = this._reportAction(context, result);
        return DetailPageTemplate(
          titleKey: PosKeys.shiftHistoryDetail,
          breadcrumb: breadcrumb,
          detailHeader: AppDetailHeader(
            titleKey: PosKeys.shiftHistoryDetail,
            status: posHistoryStatus(session),
            identity: AppDetailFields(
              fields: [
                AppDetailField(PosKeys.terminal, AppText.raw(session.terminal)),
                AppDetailField(
                  PosKeys.shiftCashier,
                  ValueOrDash(value: session.cashier),
                ),
                AppDetailField(
                  PosKeys.shiftOpened,
                  AppDateText(value: session.opened),
                ),
                AppDetailField(
                  PosKeys.shiftClosedAt,
                  AppDateText(value: session.closed),
                ),
                AppDetailField(
                  PosKeys.shiftInvoiceCount,
                  AppText.raw(session.invoices.toString()),
                ),
              ],
            ),
          ),
          sections: [
            if (report != null) AppPageSection(children: [report]),
            if (closed != null) ...[
              _amounts(PosKeys.openingBalances, closed.opening),
              _amounts(PosKeys.receipts, closed.receipts),
              _amounts(PosKeys.shiftRefunds, closed.refunds),
              _amounts(PosKeys.shiftExpenses, closed.expenses),
              AppPageSection(
                titleKey: PosKeys.reconcileHistory,
                children: [
                  if (closed.reconciliations.isEmpty)
                    const AppText(PosKeys.noResults),
                  for (final row in closed.reconciliations)
                    _reconciliation(row),
                ],
              ),
            ] else if (liveLines != null)
              AppPageSection(
                titleKey: PosKeys.shiftBalances,
                children: [
                  if (liveLines.isEmpty) const AppText(PosKeys.noResults),
                  for (final row in liveLines) _liveLine(row),
                ],
              )
            else
              const AppPageSection(
                children: [AppText(PosKeys.shiftCashierBlind)],
              ),
          ],
          sideSections: [
            if (closed != null && closed.documents.isNotEmpty)
              AppPageSection(
                titleKey: PosKeys.shiftDocuments,
                children: [
                  for (final document in closed.documents)
                    if (_documentPath(document, session.branch)
                        case final path?)
                      AppButton.raw(
                        document.label,
                        icon: AppIcons.sale,
                        variant: AppButtonVariant.outlined,
                        onPressed: () => context.push<void>(path),
                      ),
                ],
              ),
          ],
        );
      },
    );
  }
}
