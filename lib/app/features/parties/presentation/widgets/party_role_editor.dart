import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/domain/parties_repository.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_state.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_routes.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_editor_fields.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_editor_sections.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_lookup_field.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_children_section.dart';

class PartyRoleEditor extends StatefulWidget {
  const PartyRoleEditor({
    super.key, required this.cubit, this.original, this.newPage = false,
  });
  final PartyDetailCubit cubit;
  final PartyRole? original;
  final bool newPage;
  @override
  State<PartyRoleEditor> createState() => _PartyRoleEditorState();
}

class _PartyRoleEditorState extends State<PartyRoleEditor> {
  late final PartyEditorFields _fields;
  PartyReference? _selectedParty;
  bool _existing = false;
  bool _dirty = false;
  bool _invalid = false;
  bool _reviewed = false;
  PartyPartialFailure? _partial;
  PartyRole? _created;

  @override
  void initState() {
    super.initState();
    _fields = PartyEditorFields(widget.cubit.kind, widget.original);
    _existing = widget.original == null && !widget.cubit.access.manage;
  }

  @override
  void dispose() {
    _fields.dispose();
    super.dispose();
  }

  void _changed() => setState(() {
    _dirty = true;
    _invalid = false;
  });

  Future<void> _save() async {
    if (widget.cubit.state.busy || _partial != null && !_reviewed) return;
    final cubit = widget.cubit;
    final role = _fields.role(cubit.kind);
    final knownPartyId = _partial?.partyId ?? widget.original?.partyId ??
        (_existing ? _selectedParty?.id : null);
    final party = _partial != null || _existing ||
        !cubit.access.manage || widget.original?.party == null &&
            widget.original != null ? null : _fields.identity;
    if (role == null || !role.isValid ||
        knownPartyId == null && party == null ||
        !(party?.isValid ?? true)) {
      setState(() => _invalid = true);
      return;
    }
    final saved = await cubit.save(PartySaveRequest(
      role: role, party: party, partyId: knownPartyId,
      roleId: _partial?.serverRole?.id ?? widget.original?.id,
    ));
    if (!mounted) return;
    if (saved != null) {
      if (!widget.newPage) {
        Navigator.of(context).pop(saved);
      } else if (cubit.kind == PartyKind.customer) {
        setState(() {
          _created = saved;
          _dirty = false;
        });
        await cubit.loadChildren();
      } else {
        _finish(saved);
      }
      return;
    }
    final failure = cubit.state.writeFailure;
    if (failure is PartyPartialFailure) {
      setState(() {
        _partial = failure;
        _reviewed = false;
      });
    }
  }

  void _finish(PartyRole saved) {
    final cubit = widget.cubit;
    if (context.canPop()) {
      context.pop(saved.id);
    } else {
      context.goNamed(
        cubit.kind == PartyKind.supplier
            ? PartiesRoutes.supplierDetails.name
            : PartiesRoutes.customerDetails.name,
        pathParameters: {'id': saved.id.toString()},
      );
    }
  }

  Future<void> _back() async {
    if (widget.cubit.state.busy) return;
    if (_created != null) {
      _finish(_created!);
      return;
    }
    if (_dirty) {
      final leave = await showConfirmDialog(
        context, titleKey: PartyKeys.goList, messageKey: PartyKeys.dirty,
        severity: ConfirmDialogSeverity.warning,
      );
      if (!leave || !mounted) return;
    }
    if (context.canPop()) {
      // FormPageTemplate blocks unconfirmed system back, not this confirmed pop.
      Navigator.of(context).pop();
    } else {
      context.goNamed(
        widget.cubit.kind == PartyKind.supplier
            ? PartiesRoutes.suppliers.name : PartiesRoutes.customers.name,
      );
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<PartyDetailCubit, PartyDetailState>(
    bloc: widget.cubit,
    builder: (context, state) {
      if (_created != null) {
        return Scaffold(
          body: SafeArea(
            child: FormPageTemplate(
              titleKey: PartyKeys.addresses,
              child: Padding(
                padding: context.ui.padding.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state.writeFailure != null)
                      InlineBanner(messageKey: state.writeFailure!.messageKey,
                          variant: InlineBannerVariant.error),
                    PartyChildrenSection(
                      cubit: widget.cubit, state: state, role: _created!,
                    ),
                    AppButton(PartyKeys.finish,
                        onPressed: state.busy ? null : _back),
                  ],
                ),
              ),
            ),
          ),
        );
      }
      final newRole = widget.original == null;
      final title = newRole
          ? widget.cubit.kind == PartyKind.supplier
              ? PartyKeys.newSupplier : PartyKeys.newCustomer
          : PartyKeys.edit;
      final allowed = widget.cubit.access.write(widget.cubit.kind);
      final enabled = allowed && !state.busy;
      final canSave = enabled &&
          (_partial == null || _reviewed && _partial?.serverParty != null);
      final body = _body(state, enabled);
      if (!widget.newPage) {
        return AppFormDialog(
          titleKey: title, isEditing: !newRole, dirty: _dirty,
          busy: state.busy, saveEnabled: canSave,
          errorKey: state.writeFailure?.messageKey,
          onSave: _save, child: body,
        );
      }
      return Scaffold(
        body: SafeArea(
          child: FormPageTemplate(
            titleKey: title, dirty: _dirty || state.busy,
            child: Padding(
              padding: context.ui.padding.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppButton(
                    PartyKeys.goList, icon: AppIcons.back,
                    variant: AppButtonVariant.outlined,
                    onPressed: state.busy ? null : _back,
                  ),
                  if (state.writeFailure != null)
                    InlineBanner(messageKey: state.writeFailure!.messageKey,
                        variant: InlineBannerVariant.error),
                  body,
                  AppButton(CommonKeys.save, isLoading: state.busy,
                    onPressed: canSave ? _save : null),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _body(PartyDetailState state, bool enabled) => Form(
    onChanged: _changed,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_invalid)
          const InlineBanner(messageKey: PartyKeys.invalid,
              variant: InlineBannerVariant.error),
        if (_partial != null) ...[
          const InlineBanner(messageKey: PartyKeys.partialReview,
              variant: InlineBannerVariant.warning),
          if (_partial!.serverParty != null) ...[
            AppText.raw(_partial!.serverParty!.draft.name),
            if (_partial!.serverRole?.draft.code != null)
              AppText.raw(_partial!.serverRole!.draft.code!),
            AppButton(PartyKeys.acknowledge,
              onPressed: state.busy ? null :
                  () => setState(() => _reviewed = true)),
          ] else
            const AppText(PartyKeys.missingReload),
        ],
        if (widget.original == null && _partial == null) ...[
          if (widget.cubit.access.manage)
            Wrap(
              spacing: context.ui.spacing.sm,
              children: [
                AppButton(PartyKeys.newParty,
                  variant: !_existing ? AppButtonVariant.primary :
                      AppButtonVariant.outlined,
                  onPressed: enabled ? () => setState(() {
                    _existing = false;
                    _dirty = true;
                  }) : null),
                AppButton(PartyKeys.existingParty,
                  variant: _existing ? AppButtonVariant.primary :
                      AppButtonVariant.outlined,
                  onPressed: enabled ? () => setState(() {
                    _existing = true;
                    _dirty = true;
                  }) : null),
              ],
            ),
          if (_existing)
            PartyLookupField(
              label: PartyKeys.chooseParty, selected: _selectedParty,
              enabled: enabled,
              onChanged: (value) {
                _selectedParty = value;
                _changed();
              },
            ),
        ],
        if (!_existing && _partial == null)
          PartyIdentityFields(
            fields: _fields,
            enabled: enabled && widget.cubit.access.manage &&
                (widget.original == null || widget.original!.party != null),
            onChanged: _changed,
          ),
        context.ui.spacing.gap(AppSpacing.sm),
        PartyRoleFields(
          fields: _fields, kind: widget.cubit.kind, enabled: enabled,
          onChanged: _changed,
        ),
        if (widget.newPage && widget.cubit.kind == PartyKind.customer)
          const AppText(PartyKeys.addressAfterSave),
      ],
    ),
  );
}
