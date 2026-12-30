import 'package:accounting_software/app/features/inventory/transfers/domain/transfer_failures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/sticky_summary_bar/sticky_summary_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';

import '../../presentation/routing/inventory_routes.dart';
import '../domain/stock_transfer.dart';
import 'transfer_editor_cubit.dart';
import 'transfer_editor_lines.dart';
import 'transfer_keys.dart';
import 'transfer_matrix.dart';

class TransferEditorPage extends StatefulWidget {
  const TransferEditorPage({
    super.key,
    required this.editor,
    required this.onSaved,
  });
  final TransferEditorCubit editor;
  final ValueChanged<int> onSaved;
  @override
  State<TransferEditorPage> createState() => _TransferEditorPageState();
}

class _TransferEditorPageState extends State<TransferEditorPage> {
  TransferEditorCubit get editor => widget.editor;
  late final _notes = TextEditingController(text: editor.draft.notes);
  bool _confirming = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _source(int? value) async {
    if (_confirming || value == editor.draft.from) return;
    if (editor.draft.quantities.isNotEmpty) {
      _confirming = true;
      final accepted = await showConfirmDialog(
        context,
        titleKey: TransferKeys.from,
        messageKey: TransferKeys.confirmChange,
        severity: ConfirmDialogSeverity.warning,
      );
      _confirming = false;
      if (!mounted || !accepted) return;
    }
    await editor.source(value);
  }

  Future<void> _leave() async {
    if (_confirming || editor.busy || editor.scanning) return;
    if (editor.dirty) {
      _confirming = true;
      final bool confirmed;
      try {
        confirmed = await showConfirmDialog(
          context,
          titleKey: TransferKeys.detail,
          messageKey: TemplateKeys.unsavedChanges,
          severity: ConfirmDialogSeverity.warning,
        );
      } finally {
        _confirming = false;
      }
      if (!confirmed || !mounted || editor.busy || editor.scanning) return;
    }
    if (!mounted) return;
    editor.clearDirty();
    context.go(
      editor.draft.id == null
          ? InventoryRoutes.transfers.path
          : InventoryRoutes.transferPath(editor.draft.id!),
    );
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<TransferEditorCubit, TransferEditorState>(
        bloc: editor,
        builder: (context, state) {
          final draft = editor.draft;
          final enabled = !editor.busy && !editor.scanning && !editor.uncertain;
          return FormPageTemplate(
            titleKey: draft.id == null ? TransferKeys.add : TransferKeys.edit,
            dirty: editor.dirty,
            saving: editor.busy || editor.scanning,
            onDiscard: editor.clearDirty,
            onCancel: _leave,
            onSave: editor.scope.can(TransferScope.write)
                ? () async {
                    final id = await editor.save();
                    if (id != null && mounted) widget.onSaved(id);
                  }
                : null,
            saveEnabled: editor.canSave,
            saveLabelKey: TransferKeys.save,
            footerSummary: StickySummaryBar(
              items: [
                StickySummaryItem(
                  label: TransferKeys.items,
                  value: AppText.raw('${draft.quantities.length}'),
                ),
                StickySummaryItem(
                  label: TransferKeys.pieces,
                  value: AppText.raw(draft.total.toString()),
                ),
              ],
            ),
            child: FormSection(
              children: [
                if (editor.failure case final key?)
                  AppText(key, color: Theme.of(context).colorScheme.error),
                if (!editor.canSave &&
                    !editor.busy &&
                    !editor.scanning &&
                    !editor.uncertain)
                  AppText(
                    editor.invalid.isNotEmpty
                        ? TransferFailureKeys.invalidQuantity
                        : TransferKeys.invalidWarehouse,
                  ),
                CoreEntityPickerField<int>(
                  label: TransferKeys.from.tr(context: context),
                  selected: draft.from == null ? [] : [draft.from!],
                  enabled: enabled && !editor.sellableDestinationOnly,
                  options: [
                    for (final w in editor.scope.writable)
                      AppEntityOption(value: w.id, label: w.name, code: w.code),
                  ],
                  onChanged: (v) => _source(v.firstOrNull),
                ),
                CoreEntityPickerField<int>(
                  label: TransferKeys.to.tr(context: context),
                  selected: draft.to == null ? [] : [draft.to!],
                  enabled: enabled,
                  options: [
                    for (final w in editor.destinations)
                      AppEntityOption(value: w.id, label: w.name, code: w.code),
                  ],
                  onChanged: (v) => editor.destination(v.firstOrNull),
                ),
                AppTextField(
                  controller: _notes,
                  labelKey: TransferKeys.notes,
                  enabled: enabled,
                  maxLines: null,
                  onChanged: editor.notes,
                ),
                AppScanInput(
                  screenId: 'stock_transfer',
                  scanService: sl<ScanService>(),
                  enabled: !editor.busy && !editor.uncertain && editor.canEdit,
                  onScan: (event) => editor.scan(event.value),
                ),
                CoreEntityPickerField<int>(
                  label: TransferKeys.product.tr(context: context),
                  selected: const [],
                  enabled: enabled && editor.canEdit,
                  options: [
                    for (final p in editor.catalog.products.entries)
                      AppEntityOption(value: p.key, label: p.value),
                  ],
                  onChanged: (values) {
                    if (values.firstOrNull case final product?)
                      showTransferMatrix(context, editor, product);
                  },
                ),
                if (editor.loadingBalances) const AppSkeleton.line(),
                if (editor.balanceFailure case final key?) ...[
                  AppText(key),
                  AppButton(
                    TransferKeys.refresh,
                    onPressed: enabled ? editor.loadBalances : null,
                  ),
                ],
                TransferEditorLines(
                  editor: editor,
                  enabled: enabled && editor.canEdit,
                ),
              ],
            ),
          );
        },
      );
}
