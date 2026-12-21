import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_failure_keys.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_cubit.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_keys.dart';

class FinanceMasterEditor extends StatefulWidget {
  const FinanceMasterEditor({
    super.key,
    required this.cubit,
    this.original,
  });

  final FinanceMasterCubit cubit;
  final FinanceMasterRow? original;

  @override
  State<FinanceMasterEditor> createState() => _FinanceMasterEditorState();
}

class _FinanceMasterEditorState extends State<FinanceMasterEditor> {
  late final _name = TextEditingController(text: widget.original?.name);
  late final _code = TextEditingController(text: widget.original?.code);
  late final _changes = Listenable.merge([_name, _code]);
  late final FinanceMasterKind _kind;
  late String? _applies = widget.original?.appliesTo;
  late String? _payment = widget.original?.paymentType;
  late int? _glId = widget.original?.glAccountId;
  late final (String, String, String?, String?, int?) _initial;
  late Future<Either<Failure, List<FinanceGlAccount>>> _gl =
      widget.cubit.repository.glAccounts();

  static const _appliesOptions = [
    'PAYMENT',
    'EXPENSE',
    'ADJUSTMENT',
  ];

  static const _paymentOptions = [
    'SUPPLIER_PAYMENT',
    'CUSTOMER_RECEIPT',
    'EMPLOYEE_PAYMENT',
    'OWNER_WITHDRAWAL',
    'OWNER_CONTRIBUTION',
    'REFUND',
  ];

  (String, String, String?, String?, int?) get _snapshot => (
    _name.text.trim(),
    _code.text.trim(),
    _applies,
    _payment,
    _glId,
  );

  @override
  void initState() {
    super.initState();
    _kind = widget.original?.kind ?? widget.cubit.state.query.kind;
    _initial = _snapshot;
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  void _retry() {
    setState(() {
      _gl = widget.cubit.repository.glAccounts();
    });
  }

  Future<EntityEditorOutcome> _save() async {
    final draft = FinanceMasterDraft(
      kind: _kind,
      name: _name.text,
      code: _code.text,
      glAccountId: _glId,
      appliesTo: _applies,
      paymentType: _payment,
    );
    if (!draft.valid) {
      return const EntityEditorFailure(
        FinanceMasterFailureKeys.invalid,
      );
    }
    return (await widget.cubit.save(
      draft,
      original: widget.original,
    )).fold(
      (failure) => EntityEditorFailure(failure.messageKey),
      EntityEditorSuccess.new,
    );
  }

  void _apply((String, String, String?, String?, int?) values) {
    setState(() {
      _name.text = values.$1;
      _code.text = values.$2;
      _applies = values.$3;
      _payment = values.$4;
      _glId = values.$5;
    });
  }

  VoidCallback? _restore() {
    final previous = _snapshot;
    _apply(_initial);
    return () => _apply(previous);
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<Either<Failure, List<FinanceGlAccount>>>(
        future: _gl,
        builder: (context, result) {
          final accounts = result.data?.fold<List<FinanceGlAccount>?>(
            (_) => null,
            (rows) => rows,
          );
          final error = result.data?.fold<AppKey?>(
            (failure) => failure.messageKey,
            (_) => null,
          );
          final loading =
              result.connectionState != ConnectionState.done;

          return EntityEditor(
            config: EntityEditorConfig(
              titleKey: widget.original == null
                  ? FinanceMasterKeys.add
                  : FinanceMasterKeys.edit,
              isEditing: widget.original != null,
              requireDirtyToSave: widget.original != null,
              changes: _changes,
              isDirty: () => _snapshot != _initial,
              canSave: widget.cubit.canManage,
              state: loading
                  ? AppPageState.loading
                  : accounts == null
                  ? AppPageState.error
                  : AppPageState.content,
              loadError: error ?? ErrorKeys.unknown,
              onRetry: _retry,
              onRestoreOriginal:
                  widget.original == null ? null : _restore,
              onSave: _save,
              builder: (context, scope) => FormSection(
                children: [
                  const InlineBanner(
                    messageKey: FinanceMasterKeys.glAccountActivePostable,
                  ),
                  FormFieldRow(
                    children: [
                      AppTextField(
                        controller: _name,
                        labelKey: FinanceMasterKeys.name,
                        enabled: !scope.busy,
                        onChanged: (_) => scope.clearFailure(),
                      ),
                      AppTextField(
                        controller: _code,
                        labelKey: FinanceMasterKeys.code,
                        fieldWidth: AppFieldWidth.small,
                        enabled: !scope.busy,
                        onChanged: (_) => scope.clearFailure(),
                      ),
                    ],
                  ),
                  if (_kind == FinanceMasterKind.paymentReason) ...[
                    _options(
                      context,
                      FinanceMasterKeys.appliesTo,
                      _appliesOptions,
                      _applies,
                      scope,
                      (value) => _applies = value,
                    ),
                    _options(
                      context,
                      FinanceMasterKeys.paymentTypeOptional,
                      _paymentOptions,
                      _payment,
                      scope,
                      (value) => _payment = value,
                    ),
                  ],
                  CoreEntityPickerField<int>.fromSource(
                    label: FinanceMasterKeys.glAccountActivePostable.tr(
                      context: context,
                    ),
                    selected: [if (_glId != null) _glId!],
                    enabled: !scope.busy,
                    source: EntityPickerSource<int>(
                      canRead: widget.cubit.canManage,
                      options: [
                        if (_glId != null &&
                            !(accounts ?? const <FinanceGlAccount>[])
                                .any((row) => row.id == _glId))
                          AppEntityOption(
                            value: _glId!,
                            label: widget.original?.glCode ??
                                FinanceMasterKeys.unknownValue.tr(
                                  context: context,
                                ),
                          ),
                        for (final row
                            in accounts ?? const <FinanceGlAccount>[])
                          AppEntityOption(
                            value: row.id,
                            label: row.name,
                            subtitle: row.code,
                          ),
                      ],
                      canQuickAdd: false,
                    ),
                    onChanged: (ids) {
                      setState(() {
                        _glId = ids.isEmpty ? null : ids.single;
                      });
                      scope.clearFailure();
                      scope.changed();
                    },
                  ),
                ],
              ),
            ),
          );
        },
      );

  Widget _options(
    BuildContext context,
    AppKey label,
    List<String> values,
    String? selected,
    EntityEditorScope scope,
    ValueChanged<String?> change,
  ) => CoreEntityPickerField<String>.fromSource(
    label: label.tr(context: context),
    selected: [if (selected != null) selected],
    enabled: !scope.busy,
    source: EntityPickerSource<String>(
      options: [
        for (final value in values)
          AppEntityOption(
            value: value,
            label: financeMasterValueKey(value).tr(context: context),
          ),
      ],
      canQuickAdd: false,
    ),
    onChanged: (ids) {
      setState(() {
        change(ids.isEmpty ? null : ids.single);
      });
      scope.clearFailure();
      scope.changed();
    },
  );
}
