import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/money_transfer.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_failure.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/money_transfer_keys.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_detail_cubit.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_rows.dart';

Future<void> showTransferReversal(
  BuildContext context,
  TransferDetailCubit cubit,
) async {
  final row = cubit.state.transfer;
  if (row == null || !cubit.canReverse) return;
  final scope = cubit.scope;
  await showTransactionDialog<bool>(
    context,
    (_) => _Reversal(cubit, row, scope),
  );
}

class _Reversal extends StatefulWidget {
  const _Reversal(this.cubit, this.row, this.scope);

  final TransferDetailCubit cubit;
  final MoneyTransfer row;
  final Object? scope;

  @override
  State<_Reversal> createState() => _ReversalState();
}

class _ReversalState extends State<_Reversal> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  bool get _canShowDetails =>
      widget.cubit.scope == widget.scope &&
      widget.cubit.canAccessReversal(widget.row);

  bool get _allowed =>
      _canShowDetails &&
      widget.cubit.state.transfer == widget.row &&
      widget.cubit.canReverse;

  Future<EntityEditorOutcome> _submit() async {
    if (!_allowed) {
      return const EntityEditorFailure(ErpErrorKeys.permissionDenied);
    }
    final result = await widget.cubit.reverse(_reason.text);
    return result.fold(
      (failure) => EntityEditorFailure(
        failure is TransferWritePending
            ? MoneyTransferKeys.pending
            : failure.messageKey == ErpErrorKeys.invalidState
            ? MoneyTransferKeys.missingJournal
            : failure.messageKey,
      ),
      (_) => const EntityEditorSuccess(true),
    );
  }

  Widget _amount(MoneyTransferKeys label, TransferLeg leg) => Row(
    children: [
      Expanded(child: AppText(label)),
      Flexible(child: transferAmount(leg)),
    ],
  );

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: widget.cubit.access,
    builder: (_, _) => BlocBuilder<TransferDetailCubit, TransferDetailState>(
      bloc: widget.cubit,
      builder: (context, _) => _editor(context),
    ),
  );

  Widget _editor(BuildContext context) {
    final showDetails = _canShowDetails;
    return EntityEditor(
      config: EntityEditorConfig(
        titleKey: MoneyTransferKeys.reverseTitle,
        saveLabelKey: MoneyTransferKeys.reverse,
        changes: _reason,
        isDirty: () => showDetails && _reason.text.trim().isNotEmpty,
        state: showDetails ? AppPageState.content : AppPageState.error,
        loadError: ErpErrorKeys.permissionDenied,
        canSave: _allowed,
        onSave: _submit,
        footerSummary: showDetails
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _amount(MoneyTransferKeys.sent, widget.row.to),
                  _amount(MoneyTransferKeys.received, widget.row.from),
                ],
              )
            : null,
        builder: (_, scope) => FormSection(
          children: [
            const AppText(MoneyTransferKeys.reverseWarning),
            const AppText(MoneyTransferKeys.from),
            transferText(widget.row.to.account?.name),
            const AppText(MoneyTransferKeys.to),
            transferText(widget.row.from.account?.name),
            AppTextField(
              controller: _reason,
              labelKey: MoneyTransferKeys.reason,
              isRequired: true,
              validator: (value) => (value ?? '').trim().isEmpty
                  ? MoneyTransferKeys.requiredReason.tr(context: context)
                  : null,
              maxLines: 3,
              enabled: !scope.busy && _allowed,
            ),
          ],
        ),
      ),
    );
  }
}
