import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_account_models.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_keys.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_accounts_cubit.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/widgets/financial_reference_picker.dart';

class FinancialAccountEditor extends StatefulWidget {
  const FinancialAccountEditor({
    super.key, required this.cubit, this.original,
  });
  final FinancialAccountsCubit cubit;
  final FinancialAccount? original;
  @override
  State<FinancialAccountEditor> createState() => _FinancialAccountEditorState();
}

class _FinancialAccountEditorState extends State<FinancialAccountEditor> {
  late final TextEditingController _name;
  late FinancialAccountType _type;
  FinancialSource? _source;
  FinancialReference? _gl;
  int? _glId;
  Object? get _snapshot => (_name.text.trim(), _type, _source?.id, _glId);
  late final Object? _initial;
  late final _changes = Listenable.merge([_name]);

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.original?.draft.name);
    _source = widget.original?.draft.source;
    _type = _source?.type ?? FinancialAccountType.cash;
    _gl = widget.original?.glAccount;
    _glId = widget.original?.draft.glAccountId;
    _initial = _snapshot;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  VoidCallback? _restore() {
    final previous = (_name.text, _type, _source, _gl, _glId);
    setState(() {
      _name.text = widget.original?.draft.name ?? '';
      _type = widget.original!.draft.source.type;
      _source = widget.original?.draft.source;
      _gl = widget.original?.glAccount;
      _glId = widget.original?.draft.glAccountId;
    });
    return () => setState(() {
      _name.text = previous.$1;
      _type = previous.$2;
      _source = previous.$3;
      _gl = previous.$4;
      _glId = previous.$5;
    });
  }

  Future<EntityEditorOutcome> _save() async {
    final source = _source;
    if (source == null) return const EntityEditorFailure(FinancialAccountKeys.invalid);
    final draft = FinancialAccountDraft(
      name: _name.text, source: source, glAccountId: _glId,
    );
    if (!draft.isValid) {
      return const EntityEditorFailure(FinancialAccountKeys.invalid);
    }
    final result = await widget.cubit.save(draft, original: widget.original);
    return result.fold(
      (failure) => EntityEditorFailure(failure.messageKey),
      EntityEditorSuccess.new,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = widget.cubit;
    final original = widget.original;
    final source = _source;
    return EntityEditor(
      config: EntityEditorConfig(
        titleKey: original == null ? FinancialAccountKeys.add : FinancialAccountKeys.edit,
        isEditing: original != null,
        requireDirtyToSave: original != null,
        changes: _changes,
        isDirty: () => _snapshot != _initial,
        canSave: original == null ? cubit.access.manage : cubit.access.canWrite(original.draft.source.branchId),
        onRestoreOriginal: original == null ? null : _restore,
        onSave: _save,
        builder: (context, scope) => FormSection(
          children: [
            AppTextField(controller: _name,
              labelKey: FinancialAccountKeys.name, enabled: !scope.busy,
              onChanged: (_) => scope.clearFailure()),
            if (original == null) ...[
              Wrap(
                spacing: context.ui.spacing.xs,
                runSpacing: context.ui.spacing.xs,
                children: [
                  for (final type in FinancialAccountType.values)
                    AppButton(
                      type == FinancialAccountType.cash
                          ? FinancialAccountKeys.cash : FinancialAccountKeys.bank,
                      variant: type == _type
                          ? AppButtonVariant.primary : AppButtonVariant.outlined,
                      onPressed: scope.busy ? null : () {
                        if (_type == type) return;
                        _type = type;
                        _source = null;
                        setState(() {});
                  scope.clearFailure();
                  scope.changed();
                      },
                    ),
                ],
              ),
              FinancialReferencePicker<FinancialSource>(
                key: ValueKey(_type),
                label: _type == FinancialAccountType.cash
                    ? FinancialAccountKeys.cashSource
                    : FinancialAccountKeys.bankSource,
                loadPage: (search, page) => cubit.repository.sources(
                  _type, search, page, cubit.access.operatingBranches,
                ),
                allowed: () => cubit.access.manage,
                selected: source,
                id: (row) => row.id,
                name: (row) => row.name,
                subtitle: (row) => row.currency?.code,
                enabled: !scope.busy,
                onChanged: (row) {
                  _source = row;
                  setState(() {});
                  scope.clearFailure();
                  scope.changed();
                },
              ),
              const AppText(
                FinancialAccountKeys.sourceHint,
                type: AppTextType.bodySmall,
              ),
            ] else ...[
              const AppText(FinancialAccountKeys.sourceFixed),
              if (source?.name.isNotEmpty == true)
                AppText.raw(source!.name)
              else
                const AppText(FinancialAccountKeys.unknown),
            ],
            if (source != null) ...[
              const AppText(FinancialAccountKeys.currency),
              if (source.currency == null)
                const AppText(FinancialAccountKeys.unknown)
              else
                AppText.raw(source.currency!.code ?? source.currency!.name),
              const AppText(FinancialAccountKeys.branch),
              if (source.branchId == null)
                const AppText(FinancialAccountKeys.global)
              else if (source.branch == null)
                const AppText(FinancialAccountKeys.unknown)
              else
                AppText.raw(source.branch!.name),
            ],
            FinancialReferencePicker<FinancialReference>(
              label: FinancialAccountKeys.glAccount,
              loadPage: cubit.repository.glAccounts,
              allowed: () => cubit.access.manage,
              selected: _gl,
              id: (row) => row.id,
              name: (row) => row.name,
              subtitle: (row) => row.code,
              enabled: !scope.busy,
              onChanged: (row) {
                _gl = row;
                _glId = row?.id;
                setState(() {});
                scope.clearFailure();
                scope.changed();
              },
            ),
            const AppText(
              FinancialAccountKeys.glAccountHint,
              type: AppTextType.bodySmall,
            ),
            if (_glId != null)
              AppButton(
                FinancialAccountKeys.clearMapping,
                variant: AppButtonVariant.outlined,
                onPressed: scope.busy ? null : () {
                  _gl = null;
                  _glId = null;
                  setState(() {});
                  scope.clearFailure();
                  scope.changed();
                },
              ),
            if (_glId == null)
              const InlineBanner(messageKey: FinancialAccountKeys.missingGl,
                  variant: InlineBannerVariant.warning),
          ],
        ),
      ),
    );
  }
}

