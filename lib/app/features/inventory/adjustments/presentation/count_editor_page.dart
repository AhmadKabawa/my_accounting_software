import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import '../../presentation/routing/inventory_routes.dart';
import '../domain/stock_adjustment.dart';
import 'count_editor_cubit.dart';
import 'count_keys.dart';
import 'count_lines.dart';
import 'count_summary_bar.dart';
import 'count_matrix.dart';

class CountEditorPage extends StatefulWidget {
  const CountEditorPage({
    super.key,
    required this.editor,
    required this.onSaved,
    required this.onDelete,
  });
  final CountEditorCubit editor;
  final void Function(int, bool) onSaved;
  final Future<AppKey?> Function(int) onDelete;
  @override
  State<CountEditorPage> createState() => _CountEditorPageState();
}

class _CountEditorPageState extends State<CountEditorPage> {
  CountEditorCubit get editor => widget.editor;
  CountDraft get draft => editor.draft;
  late final _notes = TextEditingController(text: draft.notes);
  UnsavedChangesGuard? _guard;
  int? _branch;
  bool _confirming = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = UnsavedChangesGuardScope.maybeOf(context);
    if (_guard != scope?.guard) {
      _guard?.unregister(this);
      _guard = scope?.guard;
      _branch = scope?.activeBranchIndex;
    }
  }

  void _syncGuard() {
    _guard?.updateForm(
      key: this,
      branchIndex: _branch ?? 9,
      dirty: editor.dirty || editor.busy || editor.scanning,
      confirm: _confirmLeave,
      discard: editor.clearDirty,
    );
  }

  Future<bool> _confirmLeave() async {
    if (editor.busy || editor.scanning || _confirming) return false;
    if (!editor.dirty) return true;
    _confirming = true;
    try {
      return await showConfirmDialog(
        context,
        titleKey: CountKeys.detail,
        messageKey: TemplateKeys.unsavedChanges,
        severity: ConfirmDialogSeverity.warning,
      );
    } finally {
      _confirming = false;
    }
  }

  Future<void> _leave() async {
    if (!await _confirmLeave() || !mounted) return;
    editor.clearDirty();
    context.go(InventoryRoutes.adjustments.path);
  }

  @override
  void dispose() {
    _guard?.unregister(this);
    _notes.dispose();
    super.dispose();
  }

  Future<void> _warehouse(int? id) async {
    if (editor.busy || editor.scanning || draft.warehouse == id) return;
    if (draft.lines.isNotEmpty) {
      editor.setBusy(true);
      final yes = await showConfirmDialog(
        context,
        titleKey: CountKeys.warehouse,
        messageKey: CountKeys.confirmWarehouse,
        severity: ConfirmDialogSeverity.warning,
      );
      if (!mounted) return;
      editor.setBusy(false);
      if (!yes) return;
    }
    await editor.setWarehouse(id);
  }

  Future<void> _submit(bool post) async {
    if (!editor.canSave || (post && !draft.canPost)) return;
    editor.setBusy(true);
    try {
      if (!post && draft.uncounted > 0) {
        if (!await showConfirmDialog(
          context,
          titleKey: CountKeys.save,
          messageKey: CountKeys.confirmDrop,
          messageArgs: {'count': draft.uncounted.toString()},
          severity: ConfirmDialogSeverity.warning,
        ))
          return;
      }
      if (!mounted) return;
      if (post &&
          !await showConfirmDialog(
            context,
            titleKey: CountKeys.post,
            messageKey: CountKeys.confirmPost,
            messageArgs: {
              'gain': draft.gains.toString(),
              'loss': draft.losses.toString(),
            },
            severity: ConfirmDialogSeverity.warning,
          ))
        return;
      if (!mounted) return;
      final saved = await editor.save(postAfter: post);
      if (saved && mounted) {
        editor.clearDirty();
        editor.setBusy(false);
        widget.onSaved(draft.id!, post);
      }
    } finally {
      if (!editor.isClosed) editor.setBusy(false);
    }
  }

  Future<void> _delete() async {
    if (editor.busy || draft.id == null || !editor.canEdit) return;
    editor.setBusy(true);
    try {
      final confirmed = await showConfirmDialog(
        context,
        titleKey: CountKeys.delete,
        messageKey: CountKeys.confirmDelete,
        severity: ConfirmDialogSeverity.warning,
        onConfirm: () => widget.onDelete(draft.id!),
      );
      if (confirmed && mounted) {
        editor.clearDirty();
        editor.setBusy(false);
        context.go(InventoryRoutes.adjustments.path);
      }
    } finally {
      if (!editor.isClosed) editor.setBusy(false);
    }
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<CountEditorCubit, int>(
    bloc: editor,
    listener: (_, _) => _syncGuard(),
    builder: (context, _) {
      final enabled = !editor.busy && !editor.scanning;
      String label(AppKey k) => k.tr(context: context);
      return PopScope(
        canPop: !editor.dirty && enabled,
        onPopInvokedWithResult: (didPop, _) async {
          if (!didPop && await _confirmLeave() && context.mounted) {
            editor.clearDirty();
            Navigator.of(context).pop();
          }
        },
        child: Padding(
          padding: EdgeInsets.all(context.ui.spacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: context.ui.spacing.sm,
            children: [
              AppPageHeader(
                titleKey: draft.id == null ? CountKeys.add : CountKeys.detail,
                breadcrumb: AppBreadcrumb(
                  items: [
                    AppBreadcrumbItem(label: CountKeys.title, onTap: _leave),
                    const AppBreadcrumbItem(label: CountKeys.detail),
                  ],
                ),
                subtitle: draft.number == null
                    ? null
                    : AppText.raw(draft.number!),
              ),
              AppScanInput(
                scanService: sl<ScanService>(),
                enabled: !editor.busy && editor.canEdit && editor.balancesReady,
                onScan: (event) => editor.scan(event.value),
              ),
              Expanded(
                child: AppPageBody(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: context.ui.spacing.sm,
                    children: [
                      if (editor.failure case final key?)
                        InlineBanner(
                          messageKey: key,
                          variant: InlineBannerVariant.error,
                          onDismiss: () => editor.setFailure(null),
                        ),
                      AppCard(
                        child: FormSection(
                          children: [
                            CoreEntityPickerField<int>.fromSource(
                              label: label(CountKeys.warehouse),
                              source: EntityPickerSource(
                                canRead: editor.scope.canRead,
                                options: [
                                  for (final w in editor.scope.writable)
                                    AppEntityOption(
                                      value: w.id,
                                      label: w.name,
                                      code: w.code,
                                    ),
                                ],
                              ),
                              isRequired: true,
                              enabled: enabled,
                              selected: draft.warehouse == null
                                  ? []
                                  : [draft.warehouse!],
                              onChanged: (v) => _warehouse(v.firstOrNull),
                            ),
                            AppDatePickerField(
                              label: CountKeys.date,
                              value: draft.date,
                              lastDate: CountDates.today(),
                              enabled: enabled,
                              isRequired: true,
                              onChanged: (v) {
                                if (v != null) {
                                  draft.date = v;
                                  editor.changed();
                                }
                              },
                            ),
                            CoreEntityPickerField<CountReason>(
                              label: label(CountKeys.reason),
                              selected: [draft.reason],
                              enabled: enabled,
                              clearable: false,
                              isRequired: true,
                              options: [
                                for (final v in CountReason.values)
                                  AppEntityOption(
                                    value: v,
                                    label: label(CountKeys.reasonKey(v)),
                                  ),
                              ],
                              onChanged: (v) {
                                draft.reason =
                                    v.firstOrNull ??
                                    CountReason.countCorrection;
                                editor.changed();
                              },
                            ),
                            AppTextField(
                              controller: _notes,
                              labelKey: CountKeys.notes,
                              isRequired: draft.reason == CountReason.other,
                              enabled: enabled,
                              maxLines: 3,
                              onChanged: (v) {
                                draft.notes = v;
                                editor.changed();
                              },
                            ),
                          ],
                        ),
                      ),
                      if (!editor.balancesReady && draft.warehouse != null)
                        AppButton(
                          CountKeys.refresh,
                          onPressed: enabled
                              ? () async {
                                  editor.setBusy(true);
                                  await editor.loadBalances();
                                  if (!editor.isClosed) editor.setBusy(false);
                                }
                              : null,
                        ),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: context.ui.spacing.sm,
                          children: [
                            CoreEntityPickerField<int>(
                              label: label(CountKeys.product),
                              selected: const [],
                              enabled: editor.canSave,
                              options: [
                                for (final e in editor.catalog.products.entries)
                                  AppEntityOption(value: e.key, label: e.value),
                              ],
                              onChanged: (v) {
                                if (v.firstOrNull case final product?)
                                  showCountMatrix(context, editor, product);
                              },
                            ),
                            CoreEntityPickerField<int>(
                              label: label(CountKeys.addCategory),
                              selected: const [],
                              enabled: editor.canSave,
                              options: [
                                for (final e
                                    in editor.catalog.categories.entries)
                                  AppEntityOption(value: e.key, label: e.value),
                              ],
                              onChanged: (v) {
                                if (v.firstOrNull case final id?)
                                  editor.category(id);
                              },
                            ),
                            AppButton(
                              CountKeys.refresh,
                              icon: AppIcons.refresh,
                              onPressed: enabled && editor.canEdit
                                  ? () async {
                                      editor.setBusy(true);
                                      await editor.loadBalances(refresh: true);
                                      if (!editor.isClosed)
                                        editor.setBusy(false);
                                    }
                                  : null,
                            ),
                          ],
                        ),
                      ),
                      CountLines(
                        draft: draft,
                        catalog: editor.catalog,
                        editor: editor,
                      ),
                    ],
                  ),
                ),
              ),
              if (!draft.canPost)
                AppText(
                  draft.uncounted > 0
                      ? CountKeys.completeCounts
                      : CountKeys.noDifference,
                ),
              const AppText(CountKeys.valueOnPost),
              CountSummaryBar(draft: draft, catalog: editor.catalog),
              Wrap(
                spacing: context.ui.spacing.sm,
                runSpacing: context.ui.spacing.xs,
                children: [
                  AppButton(
                    CountKeys.save,
                    onPressed: editor.canSave ? () => _submit(false) : null,
                    variant: AppButtonVariant.secondary,
                  ),
                  AppButton(
                    CountKeys.post,
                    onPressed: editor.canSave && draft.canPost
                        ? () => _submit(true)
                        : null,
                    isLoading: editor.busy,
                  ),
                  if (draft.id != null)
                    AppButton(
                      CountKeys.delete,
                      variant: AppButtonVariant.danger,
                      onPressed: enabled ? () => _delete() : null,
                    ),
                  AppButton(
                    CommonKeys.cancel,
                    variant: AppButtonVariant.text,
                    onPressed: enabled ? _leave : null,
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
