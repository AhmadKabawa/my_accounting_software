import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_movement.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_payment_repository.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';

bool canReverseOwnerPayment(AccessCubit access, OwnerMovement movement) =>
    movement.status == 'POSTED' && access.can(Permissions.payment.cancel) &&
    access.state.snapshot?.viewableBranches.any((branch) => branch.id == movement.branchId && branch.canOperate) == true;

Future<bool?> showOwnerReversal(BuildContext context, AccessCubit access, OwnerMovement movement) =>
    !canReverseOwnerPayment(access, movement) ? Future.value() :
      showTransactionDialog<bool>(context, (_) => OwnerReversalEditor(access: access, movement: movement));

class OwnerReversalEditor extends StatefulWidget {
  const OwnerReversalEditor({super.key, required this.access, required this.movement});
  final AccessCubit access;
  final OwnerMovement movement;
  @override
  State<OwnerReversalEditor> createState() => _OwnerReversalEditorState();
}

class _OwnerReversalEditorState extends State<OwnerReversalEditor> {
  final _reason = TextEditingController();
  late final (String?, int?) _scope;
  bool _blocked = false;
  @override
  void initState() {
    super.initState();
    _scope = (widget.access.state.snapshot?.userId, widget.access.state.selectedBranchId);
  }
  bool get allowed => !_blocked &&
    _scope == (widget.access.state.snapshot?.userId, widget.access.state.selectedBranchId) &&
    canReverseOwnerPayment(widget.access, widget.movement);

  @override
  void dispose() { _reason.dispose(); super.dispose(); }

  Future<EntityEditorOutcome?> _save() async {
    if (!allowed) return const EntityEditorFailure(ErrorKeys.permission);
    if (_reason.text.trim().isEmpty) return const EntityEditorFailure(PartyKeys.invalid);
    final confirmed = await showConfirmDialog(context, titleKey: OwnerKeys.reverse,
      messageKey: OwnerKeys.confirmReverse, severity: ConfirmDialogSeverity.warning,
      messageArgs: {'id': widget.movement.id.toString()});
    if (!confirmed || !mounted) return null;
    if (!allowed) return const EntityEditorFailure(ErrorKeys.permission);
    final result = await sl<OwnerPaymentRepository>().reverse(widget.movement.id, _reason.text,
      canContinue: () => mounted && allowed);
    if (!mounted || !allowed) return const EntityEditorFailure(ErrorKeys.permission);
    return result.fold((failure) {
      if (failure is OwnerPaymentPending) setState(() => _blocked = true);
      return EntityEditorFailure(failure.messageKey);
    }, (_) => const EntityEditorSuccess(true));
  }
  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: widget.access,
    builder: (_, _) => EntityEditor(config: EntityEditorConfig(
      titleKey: OwnerKeys.reverse, saveLabelKey: OwnerKeys.reverse,
      changes: _reason, isDirty: () => _reason.text.trim().isNotEmpty,
      canSave: allowed, onSave: _save,
      builder: (_, scope) => FormSection(children: [
        if (_blocked) const AppText(OwnerKeys.pending),
        AppTextField(controller: _reason, labelKey: OwnerKeys.reverseReason,
          enabled: allowed && !scope.busy, isRequired: true, onChanged: (_) => scope.clearFailure()),
      ]),
    )),
  );
}
