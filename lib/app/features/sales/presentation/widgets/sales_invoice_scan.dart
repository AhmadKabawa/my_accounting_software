import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/domain/sales_invoice_lookup.dart';
import 'package:accounting_software/app/features/sales/domain/sales_query.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_routes.dart';

class SalesInvoiceScanAction extends StatelessWidget {
  const SalesInvoiceScanAction({
    super.key,
    required this.query,
    required this.isPageActive,
    this.pos,
  });

  final SalesQuery query;
  final SalesPosEntry? pos;
  final bool Function() isPageActive;

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    final initial = access.state;
    final filters = query.effectiveFilters;
    final branchId =
        pos?.branchId ??
        int.tryParse(filters[SalesFilter.branch]?.id ?? '') ??
        initial.selectedBranchId;
    final sessionId =
        pos?.sessionId ?? int.tryParse(filters[SalesFilter.session]?.id ?? '');
    final canViewBranch =
        initial.snapshot?.branches.any(
          (branch) => branch.id == branchId && branch.canView,
        ) ??
        false;

    return AppIconButton(
      AppIcons.scan,
      tooltipKey: SalesKeys.scanInvoice,
      disabledReasonKey: branchId == null ? SalesKeys.scanBranchRequired : null,
      onPressed:
          branchId == null || !access.can(SalesRoutes.view) || !canViewBranch
          ? null
          : () async {
              bool isCurrent() =>
                  context.mounted &&
                  isPageActive() &&
                  !access.isClosed &&
                  identical(access.state, initial) &&
                  access.can(SalesRoutes.view);
              final id = await showAppFormDialog<int>(
                context,
                (_) => SalesInvoiceScanDialog(
                  lookup: sl<SalesInvoiceLookup>(),
                  scanService: sl<ScanService>(),
                  branchId: branchId,
                  sessionId: sessionId,
                  isCurrent: isCurrent,
                ),
              );
              if (id != null && context.mounted && isCurrent()) {
                await SalesRoutes.push(context, SalesRoutes.invoice(id));
              }
            },
    );
  }
}

/// One read-only lookup at a time; a failed scan remains correctable.
class SalesInvoiceScanDialog extends StatefulWidget {
  const SalesInvoiceScanDialog({
    super.key,
    required this.lookup,
    required this.scanService,
    required this.branchId,
    required this.sessionId,
    required this.isCurrent,
  });

  final SalesInvoiceLookup lookup;
  final ScanService scanService;
  final int branchId;
  final int? sessionId;
  final bool Function() isCurrent;

  @override
  State<SalesInvoiceScanDialog> createState() => _SalesInvoiceScanDialogState();
}

class _SalesInvoiceScanDialogState extends State<SalesInvoiceScanDialog> {
  final _editor = GlobalKey<EntityEditorState>();
  String _query = '';
  bool _busy = false;
  bool _completed = false;

  Future<EntityEditorOutcome?> _lookup(
    String raw, {
    bool normalized = false,
  }) async {
    if (_busy || _completed || !mounted) return null;
    if (!widget.isCurrent()) {
      return EntityEditorFailure(const PermissionFailure().messageKey);
    }
    final number = normalized ? raw : ScanInputNormalizer.normalize(raw);
    if (number.isEmpty) return null;
    setState(() => _busy = true);
    try {
      final result = await widget.lookup.find(
        number,
        branchId: widget.branchId,
        sessionId: widget.sessionId,
      );
      if (!mounted) return null;
      if (!widget.isCurrent()) {
        return EntityEditorFailure(const PermissionFailure().messageKey);
      }
      return result.fold<EntityEditorOutcome>(
        (failure) => EntityEditorFailure(failure.messageKey),
        (id) {
          _completed = true;
          return EntityEditorSuccess(id);
        },
      );
    } catch (_) {
      return EntityEditorFailure(const UnexpectedFailure().messageKey);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // Keyboard and camera submission share the same scoped lookup and the
  // editor's outcome handling as the Open footer action.
  Future<bool> _submitScan(String raw, {bool normalized = false}) async {
    final outcome = await _lookup(raw, normalized: normalized);
    final editor = _editor.currentState;
    if (!mounted || outcome == null || editor == null) return false;
    editor.handleOutcome(outcome);
    return outcome is EntityEditorSuccess;
  }

  @override
  Widget build(BuildContext context) => EntityEditor(
    key: _editor,
    config: EntityEditorConfig(
      titleKey: SalesKeys.scanInvoice,
      saveLabelKey: SalesKeys.open,
      isDirty: () => false,
      requireDirtyToSave: false,
      canSave: !_completed && _query.trim().isNotEmpty,
      saving: _busy,
      onSave: () => _lookup(_query),
      builder: (_, scope) => AppScanInput(
        screenId: 'invoice_lookup',
        continuousScan: false,
        scanService: widget.scanService,
        labelKey: SalesKeys.number,
        enabled: !_busy && !_completed,
        onScan: (event) => _submitScan(event.value, normalized: true),
        onQuerySubmitted: _submitScan,
        onQueryChanged: (value) {
          scope.clearFailure();
          setState(() => _query = value);
        },
      ),
    ),
  );
}
