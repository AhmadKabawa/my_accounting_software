import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/print_templates/presentation/cubit/print_templates_list_cubit.dart';

import 'editor/print_template_editor_history.dart';
import 'editor/print_template_editor_save_service.dart';
import 'editor/print_template_editor_panels.dart';
import 'editor/print_template_structure_panel.dart';
import 'editor/print_template_preview.dart';
import 'editor/print_template_settings_panel.dart';
import 'editor/print_template_editor_toolbar.dart';
import 'localization/print_template_editor_keys.dart';
class PrintTemplateEditorScreen extends StatefulWidget {
  const PrintTemplateEditorScreen({
    super.key,
    required this.templateId,
    this.duplicate = false,
    required this.cubit,
  });
  final String templateId;
  final bool duplicate;
  final PrintTemplatesListCubit cubit;
  @override
  State<PrintTemplateEditorScreen> createState() =>
      _PrintTemplateEditorScreenState();
}
class _PrintTemplateEditorScreenState extends State<PrintTemplateEditorScreen> {
  PrintTemplateEditorHistory? _history;
  PrintTemplate? _initialTemplate;
  StoredPrintTemplate? _original;
  int? _selectedIndex;
  bool _loading = true;
  bool _saving = false;
  bool _readOnly = false;
  AppKey? _error;
  PrintTemplate get _template => _history!.value;
  bool get _dirty => _history?.isDirty ?? false;
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    if (mounted) setState(() { _loading = true; _error = null; });
    final result = await widget.cubit.loadForEditor(
      templateId: widget.templateId,
    );
    if (!mounted) { return; }
    result.fold(
      (failure) => setState(() {
        _loading = false;
        _error = failure.messageKey;
      }),
      (stored) {
        final source = stored?.template ?? PrintTemplate(
          id: 'draft',
          name: '',
          kind: PrintTemplateKind.label,
          printerRole: PrinterRole.label,
          widthMm: 50,
          heightMm: 30,
          schemaVersion: 1,
          elements: const [],
        );
        _original = stored;
        _readOnly = stored?.isBuiltIn == true && !widget.duplicate;
        final draft = widget.duplicate
            ? source.copyWith(id: 'draft', name: '')
            : source;
        setState(() {
          _initialTemplate = draft;
          _history = PrintTemplateEditorHistory(draft);
          _loading = false;
          _error = null;
        });
      },
    );
  }
  void _change(PrintTemplate next) {
    if (_saving || _readOnly || _history == null) return;
    setState(() {
      _history!.apply(next);
      _error = null;
    });
  }
  void _changeElement(PrintTemplateElement element) {
    final index = _selectedIndex;
    if (index == null || index >= _template.elements.length) return;
    final elements = [..._template.elements]..[index] = element;
    _change(_template.copyWith(elements: elements));
  }
  void _add(PrintTemplateElement element) {
    if (_history == null) { return; }
    final before = _template.elements.length;
    setState(() {
      _history!.insert(element);
      _error = null;
      _selectedIndex = _history!.value.elements.isEmpty
          ? null
          : _history!.value.elements.length - 1;
    });
    if (_history!.value.elements.length == before) {
      setState(() => _error = PrintTemplateEditorKeys.elementLimit);
    }
  }
  void _move(int from, int to) => setState(() { _history!.move(from, to); _selectedIndex = to; _error = null; });
  void _duplicate(int index) {
    final before = _template.elements.length;
    setState(() {
      _history!.duplicate(index);
      _selectedIndex = _history!.value.elements.length > index + 1
          ? index + 1
          : index;
      _error = _history!.value.elements.length == before
          ? PrintTemplateEditorKeys.elementLimit
          : null;
    });
  }
  void _remove(int index) => setState(() {
    _history!.remove(index);
    _selectedIndex = _history!.value.elements.isEmpty ? null : index.clamp(0, _history!.value.elements.length - 1).toInt();
    _error = null;
  });
  void _undo() => setState(() {
    if (_history == null) return;
    _history!.undo();
    _error = null;
    if (_selectedIndex != null && _selectedIndex! >= _template.elements.length) _selectedIndex = null;
  });
  void _redo() => setState(() { _history?.redo(); _error = null; });
  PrintTemplateDecodeError? _validationError() {
    if (_history == null) return PrintTemplateDecodeError.invalidShape;
    final decoded = PrintTemplateCodec.decode(
      PrintTemplateCodec.encode(_template.copyWith(name: _template.name.trim())),
    );
    return decoded is PrintTemplateDecodeFailure ? decoded.error : null;
  }
  Future<void> _save() async {
    if (_saving ||
        !context.read<AccessCubit>().can(Permissions.printTemplates.manage) ||
        !widget.cubit.canManage || _readOnly || _history == null) return;
    setState(() { _saving = true; _error = null; });
    final navigator = Navigator.of(context);
    final result = await PrintTemplateEditorSaveService.save(
      draft: _template,
      cubit: widget.cubit,
      original: _original,
      duplicate: widget.duplicate,
      assetResolver: sl.isRegistered<PrintStorageImageAssetResolver>()
          ? sl<PrintStorageImageAssetResolver>()
          : null,
    );
    if (!mounted) return;
    if (result.errorKey != null || result.saved == null) {
      setState(() {
        _saving = false;
        _error = result.errorKey ?? PrintTemplateEditorKeys.editorLoadFailed;
      });
      return;
    }
    _history!.markSaved(result.saved!.template);
    setState(() => _saving = false);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted && navigator.mounted) { navigator.pop(true); }
  }
  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    final hasPermission = access.state.isReady &&
        access.can(Permissions.printTemplates.manage);
    final allowed = hasPermission && widget.cubit.canManage;
    final validation = _validationError();
    final assetKeys = widget.cubit.existingAssetKeys.toList()..sort();
    final canEdit = allowed && !_readOnly && !_saving && !_loading;
    return Scaffold(
      body: SafeArea(
        child: FormPageTemplate(
      titleKey: PrintTemplateEditorKeys.editor,
      contentWidth: AppComponentSize.detailContentWidth,
      state: _loading ? AppPageState.loading :
          _error != null && _history == null ? AppPageState.error : AppPageState.content,
      errorKey: _error ?? PrintTemplateEditorKeys.editorLoadFailed,
      dirty: _dirty,
      saving: _saving,
      saveEnabled: canEdit && _dirty && validation == null,
      onSave: _save,
      onCancel: () => context.pop(false),
      onDiscard: () {
        if (_history == null) return;
        setState(() {
          _history = PrintTemplateEditorHistory(_initialTemplate!);
        });
      },
      child: _history == null
          ? Column(children: [AppButton(PrintTemplateKeys.reload, onPressed: _load)])
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PrintTemplateEditorToolbar(
                  dirty: _dirty,
                  canUndo: _history!.canUndo,
                  canRedo: _history!.canRedo,
                  enabled: canEdit,
                  onUndo: _undo,
                  onRedo: _redo,
                ),
                if (_readOnly)
                  AppCard(child: AppText(PrintTemplateEditorKeys.builtInReadOnly)),
                if (!hasPermission)
                  AppCard(child: AppText(ErrorKeys.permission))
                else if (!widget.cubit.canManage)
                  AppCard(child: AppText(PrintTemplateKeys.remoteUnavailable)),
                if (_error != null && _history != null)
                  AppCard(child: AppText(_error!)),
                if (validation != null && _dirty && _template.name.trim().isNotEmpty)
                  AppCard(child: AppText(PrintTemplateEditorKeys.invalidTemplate)),
                context.ui.spacing.gap(AppSpacing.md),
                PrintTemplateSettingsPanel(
                  template: _template,
                  enabled: canEdit,
                  assetKeys: assetKeys,
                  onChanged: _change,
                ),
                context.ui.spacing.gap(AppSpacing.md),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >=
                        AppComponentSize.detailContentWidth.of(context);
                    final structure = PrintTemplateStructurePanel(
                      elements: _template.elements,
                      assetKeys: assetKeys,
                      selectedIndex: _selectedIndex,
                      onSelect: (index) => setState(() => _selectedIndex = index),
                      onAdd: _add,
                      onMove: _move,
                      onDuplicate: _duplicate,
                      onRemove: _remove,
                      enabled: canEdit,
                    );
                    final preview = PrintTemplatePreview(
                      template: _template,
                      renderer: sl<PrintTemplateRenderer>(),
                    );
                    final properties = PrintTemplateEditorPanels(
                      element: _selectedIndex == null
                          ? null
                          : _template.elements[_selectedIndex!],
                      assetKeys: assetKeys,
                      onChanged: _changeElement,
                      enabled: canEdit,
                    );
                    if (wide) {
                      return Row(
                        key: const ValueKey('print-editor-wide-layout'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: structure),
                          context.ui.spacing.gap(
                            AppSpacing.md,
                            axis: Axis.horizontal,
                          ),
                          Expanded(flex: 4, child: preview),
                          context.ui.spacing.gap(
                            AppSpacing.md,
                            axis: Axis.horizontal,
                          ),
                          Expanded(flex: 3, child: properties),
                        ],
                      );
                    }
                    return Column(
                      key: const ValueKey('print-editor-stacked-layout'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        preview,
                        context.ui.spacing.gap(AppSpacing.md),
                        structure,
                        context.ui.spacing.gap(AppSpacing.md),
                        properties,
                      ],
                    );
                  },
                ),
              ],
            ),
        ),
      ),
    );
  }
}
