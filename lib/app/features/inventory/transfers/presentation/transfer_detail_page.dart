import 'package:accounting_software/app/features/inventory/transfers/domain/transfer_failures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/status_stepper/status_stepper.dart';

import '../../adjustments/domain/count_catalog.dart';
import '../../presentation/routing/inventory_routes.dart';
import '../data/transfer_repository.dart';
import '../domain/stock_transfer.dart';
import 'transfer_keys.dart';
import 'transfer_list_page.dart';
import 'transfer_operation.dart';
import 'transfer_product_lines.dart';

class TransferDetailPage extends StatefulWidget {
  const TransferDetailPage({super.key, required this.repository, required this.access, required this.row, required this.catalog, required this.lines, required this.onChanged});
  final TransferRepository repository;
  final AccessCubit access;
  final StockTransfer row;
  final CountCatalog catalog;
  final List<TransferLine> lines;
  final VoidCallback onChanged;
  @override
  State<TransferDetailPage> createState() => _TransferDetailPageState();
}

class _TransferDetailPageState extends State<TransferDetailPage> {
  TransferScope get scope => TransferScope(widget.access.state.isReady ? widget.access.state.snapshot : null);
  StockTransfer get row => widget.row;
  Map<int, Decimal>? _balances;
  AppKey? _failure;
  bool _busy = false, _uncertain = false, _loading = false;

  @override
  void initState() {
    super.initState();
    _availability();
  }

  Future<void> _availability() async {
    if (row.status != TransferStatus.draft || !scope.canAction(TransferAction.approve) ||
        !scope.operates(row.from)) return;
    setState(() => _loading = true);
    final before = scope.snapshot;
    final result = await widget.repository.balances(row.from, scope);
    if (!mounted || before != scope.snapshot) return;
    setState(() {
      _balances = result.fold((_) => null, (values) => values);
      _loading = false;
    });
  }

  TransferBlock? _block(TransferAction action) =>
      scope.block(action, row, widget.lines, available: _balances);

  Future<void> _run(TransferAction action) async {
    if (_busy || _uncertain || _block(action) != null) return;
    setState(() { _busy = true; _failure = null; });
    try {
      if (action == TransferAction.ship || action == TransferAction.receive) {
        final receiving = action == TransferAction.receive;
        final before = scope.snapshot;
        final damaged = receiving
            ? await widget.repository.damagedWarehouse(row, scope) : null;
        if (!mounted || before != scope.snapshot) return;
        final result = await showTransferOperation(
          context, lines: widget.lines, catalog: widget.catalog,
          receiving: receiving, damagedAvailable: damaged?.fold((_) => false, (r) => r) ?? false,
          submit: (shipment, receipt) async {
            if (before != scope.snapshot) return const EntityEditorFailure(TransferFailureKeys.warehouseDenied);
            final res = await widget.repository.transition(
              row, scope, action, widget.lines, shipment: shipment, receipt: receipt,
            );
            return res.fold((f) {
              if (f is TransferUncertain) _uncertain = true;
              return EntityEditorFailure(f.messageKey);
            }, (_) => const EntityEditorSuccess(true));
          },
        );
        if (!mounted) return;
        if (result == true) widget.onChanged();
        return;
      }

      final confirmKey = switch (action) {
        TransferAction.approve => TransferKeys.confirmApprove,
        TransferAction.delete => TransferKeys.confirmDelete,
        _ => TransferKeys.confirmCancel,
      };
      if (!await showConfirmDialog(context, titleKey: TransferKeys.detail, messageKey: confirmKey, severity: ConfirmDialogSeverity.warning) || !mounted) return;
      final result = await widget.repository.transition(row, scope, action, widget.lines);
      if (!mounted) return;
      result.fold((f) {
        _failure = f.messageKey;
        _uncertain = f is TransferUncertain;
      }, (_) {
        if (action == TransferAction.delete) {
          context.go(InventoryRoutes.transfers.path);
        } else {
          widget.onChanged();
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  AppButton _action(TransferAction action, TransferKeys key, {bool secondary = false}) {
    final block = _block(action);
    return AppButton(key, variant: secondary ? AppButtonVariant.outlined : AppButtonVariant.primary,
      onPressed: _busy || _uncertain || block != null ? null : () => _run(action));
  }

  @override
  Widget build(BuildContext context) {
    final primary = switch (row.status) {
      TransferStatus.draft => (TransferAction.approve, TransferKeys.approve),
      TransferStatus.approved => (TransferAction.ship, TransferKeys.ship),
      TransferStatus.inTransit => (TransferAction.receive, TransferKeys.receive),
      _ => null,
    };
    Widget stamp(DateTime? date, String? actor) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (date == null) const AppText(TransferKeys.unavailable) else AppDateText(value: date),
        transferValue(actor),
      ],
    );
    return DetailPageTemplate(
      titleKey: TransferKeys.detail,
      breadcrumb: transferBreadcrumb(context, detail: true),
      detailHeader: AppDetailHeader(
        titleKey: TransferKeys.detail,
        identity: AppText.raw(row.number),
        status: transferStatus(row.status),
        actions: [
          if (primary != null && scope.canAction(primary.$1)) _action(primary.$1, primary.$2),
          if (scope.can(TransferScope.write)) ...[
            if (row.status == TransferStatus.draft)
              AppButton(TransferKeys.edit, variant: AppButtonVariant.outlined,
                onPressed: _busy || _uncertain || !scope.operates(row.from) ? null
                  : () => context.replace(InventoryRoutes.transferPath(row.id, edit: true))),
            _action(TransferAction.cancel, TransferKeys.cancel, secondary: true),
            _action(TransferAction.delete, TransferKeys.delete, secondary: true),
          ],
        ],
      ),
      sections: [
        AppPageSection(children: [
          if (_failure case final failure?) AppText(failure),
          if (primary != null && scope.canAction(primary.$1))
            if (_block(primary.$1) case final block?)
              AppText(TransferFailureKeys.forBlock(block)),
          if (scope.can(TransferScope.write) && !scope.operates(row.from) &&
              (row.status == TransferStatus.draft || row.status == TransferStatus.approved))
            const AppText(TransferFailureKeys.warehouseDenied),
          if (scope.can(TransferScope.write) &&
              row.status != TransferStatus.draft && row.status != TransferStatus.approved)
            const AppText(TransferFailureKeys.invalidState),
          if (_uncertain) ...[
            const AppText(TransferFailureKeys.unknownOutcome),
            AppButton(TransferKeys.refresh, onPressed: _busy ? null : widget.onChanged),
          ],
          if (_loading) const AppSkeleton.line(),
          if (row.status == TransferStatus.draft && scope.canAction(TransferAction.approve) && _balances == null && !_loading)
            AppButton(TransferKeys.refresh, onPressed: _busy ? null : _availability),
          StatusStepper(
            steps: row.status == TransferStatus.cancelled
                ? const [StatusStep(label: TransferKeys.cancelled)]
                : const [
                    StatusStep(label: TransferKeys.draft),
                    StatusStep(label: TransferKeys.approved),
                    StatusStep(label: TransferKeys.transit),
                    StatusStep(label: TransferKeys.received),
                  ],
            currentIndex: row.status == TransferStatus.cancelled ? 0 : row.status.index,
          ),
          AppDetailFields(fields: [
            AppDetailField(TransferKeys.from, transferValue(scope.warehouseName(row.from))),
            AppDetailField(TransferKeys.to, transferValue(scope.warehouseName(row.to))),
            AppDetailField(TransferKeys.notes, transferValue(row.notes)),
            AppDetailField(TransferKeys.date, stamp(row.requestedAt, row.creator)),
            AppDetailField(TransferKeys.approved, stamp(row.approvedAt, row.approver)),
            AppDetailField(TransferKeys.shipped, stamp(row.shippedAt, row.shipper)),
            AppDetailField(TransferKeys.received, stamp(row.receivedAt, row.receiver)),
          ]),
        ]),
        AppPageSection(
          children: [
            TransferProductLines<TransferLine>(
              lines: widget.lines,
              catalog: widget.catalog,
              recordId: (line) => line.id,
              variantId: (line) => line.variantId,
              quantity: (line) => line.requested,
              quantityLabel: TransferKeys.requested,
              buildLine: (context, line) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: context.ui.spacing.sm,
                children: [
                  transferValue(widget.catalog.variants[line.variantId]?.label),
                  AppDetailFields(
                    fields: [
                      AppDetailField(
                        TransferKeys.requested,
                        transferValue(line.requested),
                      ),
                      AppDetailField(
                        TransferKeys.shipped,
                        transferValue(line.shipped),
                      ),
                      AppDetailField(
                        TransferKeys.receivedQuantity,
                        transferValue(line.received),
                      ),
                      AppDetailField(
                        TransferKeys.damaged,
                        transferValue(line.damaged),
                      ),
                      AppDetailField(
                        TransferKeys.missing,
                        transferValue(line.missing),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        if (scope.canCosts)
          const AppPageSection(children: [
            AppText(TransferKeys.unitCost),
            AppText(TransferKeys.lossValue),
            AppText(TransferKeys.costCurrencyUnknown),
          ]),
      ],
    );
  }
}
