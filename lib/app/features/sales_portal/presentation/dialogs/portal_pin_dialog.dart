import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:flutter/material.dart';

import '../localization/portal_keys.dart';

Future<bool?> portalPinDialog(
  BuildContext context, {
  required bool entering,
  required bool Function(String) accept,
}) => showTransactionDialog<bool>(context, (_) => _Pin(entering, accept));

class _Pin extends StatefulWidget {
  const _Pin(this.entering, this.accept);
  final bool entering;
  final bool Function(String) accept;

  @override
  State<_Pin> createState() => _PinState();
}

class _PinState extends State<_Pin> {
  final pin = TextEditingController();
  final repeat = TextEditingController();

  @override
  void dispose() {
    pin.dispose();
    repeat.dispose();
    super.dispose();
  }

  Future<EntityEditorOutcome> submit() async {
    if (!RegExp(r'^[0-9]{4,8}$').hasMatch(pin.text) ||
        (widget.entering && pin.text != repeat.text) ||
        !widget.accept(pin.text)) {
      return const EntityEditorFailure(PortalKeys.pinError);
    }
    return const EntityEditorSuccess(true);
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.entering ? PortalKeys.customerView : PortalKeys.leaveView;
    return EntityEditor(
      config: EntityEditorConfig(
        titleKey: title,
        saveLabelKey: title,
        changes: Listenable.merge([pin, repeat]),
        isDirty: () => pin.text.isNotEmpty || repeat.text.isNotEmpty,
        canSave: true,
        onSave: submit,
        footerSummary: const AppText(PortalKeys.pinHint),
        builder: (_, scope) => FormSection(children: [
          for (final field in [pin, if (widget.entering) repeat])
            AppTextField(
              controller: field,
              labelKey: field == pin ? PortalKeys.pin : PortalKeys.repeatPin,
              keyboardType: TextInputType.number,
              obscureText: true,
              enabled: !scope.busy,
              isRequired: true,
              onChanged: (_) => scope.clearFailure(),
            ),
        ]),
      ),
    );
  }
}
