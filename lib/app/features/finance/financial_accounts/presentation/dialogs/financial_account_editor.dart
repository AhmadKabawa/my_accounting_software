import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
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
  bool _busy = false;
  bool _dirty = false;
  AppKey? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.original?.draft.name);
    _source = widget.original?.draft.source;
    _type = _source?.type ?? FinancialAccountType.cash;
    _gl = widget.original?.glAccount;
    _glId = widget.original?.draft.glAccountId;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _changed() => setState(() {
    _dirty = true;
    _error = null;
  });

  Future<void> _save() async {
    if (_busy) return;
    final source = _source;
    if (source == null) return;
    final draft = FinancialAccountDraft(
      name: _name.text, source: source, glAccountId: _glId,
    );
    if (!draft.isValid) {
      setState(() => _error = FinancialAccountKeys.invalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.cubit.save(draft, original: widget.original);
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _busy = false;
        _error = failure.messageKey;
      }),
      (row) => Navigator.of(context).pop(row),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = widget.cubit;
    final original = widget.original;
    final source = _source;
    return AppFormDialog(
      titleKey: original == null ? FinancialAccountKeys.add
          : FinancialAccountKeys.edit,
      isEditing: original != null,
      dirty: _dirty,
      busy: _busy,
      saveEnabled: source != null && cubit.access.canWrite(source.branchId),
      errorKey: _error,
      onSave: _save,
      child: Form(
        onChanged: _changed,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(controller: _name,
              labelKey: FinancialAccountKeys.name, enabled: !_busy),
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
                      onPressed: _busy ? null : () {
                        if (_type == type) return;
                        _type = type;
                        _source = null;
                        _changed();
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
                enabled: !_busy,
                onChanged: (row) {
                  _source = row;
                  _changed();
                },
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
              enabled: !_busy,
              onChanged: (row) {
                _gl = row;
                _glId = row?.id;
                _changed();
              },
            ),
            if (_glId != null)
              AppButton(
                FinancialAccountKeys.clearMapping,
                variant: AppButtonVariant.outlined,
                onPressed: _busy ? null : () {
                  _gl = null;
                  _glId = null;
                  _changed();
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

