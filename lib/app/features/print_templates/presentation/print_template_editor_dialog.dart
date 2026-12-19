import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/print_templates/presentation/cubit/print_templates_list_cubit.dart';

class PrintTemplateEditorDialog extends StatefulWidget {
  const PrintTemplateEditorDialog({
    super.key,
    required this.cubit,
    this.original,
    this.duplicate = false,
  });

  final PrintTemplatesListCubit cubit;
  final StoredPrintTemplate? original;
  final bool duplicate;

  @override
  State<PrintTemplateEditorDialog> createState() =>
      _PrintTemplateEditorDialogState();
}

class _PrintTemplateEditorDialogState extends State<PrintTemplateEditorDialog> {
  late final TextEditingController _name;
  late final PrintTemplate _template;
  bool _busy = false;
  bool _dirty = false;
  AppKey? _error;

  bool get _editing => widget.original != null && !widget.duplicate;

  @override
  void initState() {
    super.initState();
    _template = widget.original?.template ??
        PrintTemplate(
          id: 'draft',
          name: '',
          kind: PrintTemplateKind.label,
          printerRole: PrinterRole.label,
          widthMm: 50,
          heightMm: 30,
          schemaVersion: 1,
          elements: const [],
        );
    _name = TextEditingController(
      text: widget.duplicate ? '' : widget.original?.template.name ?? '',
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final name = _name.text.trim();
    if (name.isEmpty || name.length > 100) {
      setState(() => _error = PrintTemplateKeys.invalidName);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.cubit.saveTemplate(
      template: _template.copyWith(name: name),
      original: widget.original,
      duplicate: widget.duplicate,
    );
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _busy = false;
        _error = failure.messageKey;
      }),
      (_) => Navigator.of(context).pop(true),
    );
  }

  @override
  Widget build(BuildContext context) => AppFormDialog(
    titleKey: widget.duplicate
        ? PrintTemplateKeys.duplicate
        : _editing
        ? PrintTemplateKeys.rename
        : PrintTemplateKeys.create,
    isEditing: _editing,
    dirty: _dirty,
    busy: _busy,
    saveEnabled: widget.cubit.canManage && !_busy,
    errorKey: _error,
    onSave: _save,
    child: Form(
      onChanged: () => setState(() {
        _dirty = true;
        _error = null;
      }),
      child: AppTextField(
        controller: _name,
        labelKey: PrintTemplateKeys.templateName,
        enabled: !_busy,
        autofocus: !_editing,
        inputFormatters: [LengthLimitingTextInputFormatter(100)],
        textCapitalization: TextCapitalization.sentences,
      ),
    ),
  );
}
