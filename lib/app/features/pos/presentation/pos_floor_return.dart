import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import '../domain/pos_portal_models.dart';
import 'pos_controller.dart';
import 'localization/pos_floor_keys.dart';

Future<bool?> returnFloorOrder(
  BuildContext context,
  PosController controller,
  PosPortalInboxRow row,
) => showTransactionDialog<bool>(context, (_) => _Reason(controller, row));

class _Reason extends StatefulWidget {
  const _Reason(this.controller, this.row);
  final PosController controller;
  final PosPortalInboxRow row;
  @override
  State<_Reason> createState() => _ReasonState();
}

class _ReasonState extends State<_Reason> {
  final reason = TextEditingController();
  PosController get c => widget.controller;
  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  Future<EntityEditorOutcome> _save() async {
    final text = reason.text.trim();
    if (text.isEmpty || text.runes.length > 300)
      return const EntityEditorFailure(PosFloorKeys.invalidReason);
    if (!c.floorReady) return const EntityEditorFailure(PosFloorKeys.scope);
    if (await c.relinquishFloorOrder(widget.row, reason: text))
      return const EntityEditorSuccess(true);
    return EntityEditorFailure(c.notice ?? PosFloorKeys.outdated);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: c.access,
    builder: (context, _) => EntityEditor(
      config: EntityEditorConfig(
        titleKey: PosFloorKeys.sendBack,
        saveLabelKey: PosFloorKeys.sendBack,
        changes: reason,
        isDirty: () => reason.text.isNotEmpty,
        canSave: c.floorAllowed,
        onSave: _save,
        footerSummary: c.floorAllowed
            ? AppText.raw(
                PosFloorKeys.order.tr(
                  context: context,
                  namedArgs: {'number': widget.row.orderNo.toString()},
                ),
              )
            : null,
        builder: (_, scope) => FormSection(
          children: [
            if (c.floorAllowed)
              AppTextField(
                controller: reason,
                labelKey: PosFloorKeys.reason,
                enabled: !scope.busy,
                isRequired: true,
                onChanged: (_) => scope.clearFailure(),
              )
            else
              const AppText(PosFloorKeys.scope),
          ],
        ),
      ),
    ),
  );
}
