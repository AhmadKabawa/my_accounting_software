import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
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
  late final Object _initial;
  late final Listenable _changes;
  Object get _snapshot => (_fields.snapshot, _existing, _selectedParty?.id);
  bool _reviewed = false;
  PartyPartialFailure? _partial;
  PartyRole? _created;

  @override
  void initState() {
    super.initState();
    _fields = PartyEditorFields(widget.cubit.kind, widget.original);
    _existing = widget.original == null && !widget.cubit.access.manage;
    _initial = _snapshot;
    _changes = Listenable.merge(_fields.controllers);
  }

  @override
  void dispose() {
    _fields.dispose();
    super.dispose();
  }

  Future<EntityEditorOutcome> _save() async {
    if (widget.cubit.state.busy || _partial != null && (!_reviewed || _partial?.serverParty == null)) {
      return const EntityEditorFailure(PartyKeys.invalid);
    }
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
      return const EntityEditorFailure(PartyKeys.invalid);
    }
    final saved = await cubit.save(PartySaveRequest(
      role: role, party: party, partyId: knownPartyId,
      roleId: _partial?.serverRole?.id ?? widget.original?.id,
    ));
    if (saved != null) return EntityEditorSuccess(saved);
    final failure = cubit.state.writeFailure;
    if (mounted && failure is PartyPartialFailure) {
      setState(() {
        _partial = failure;
        _reviewed = false;
      });
    }
    return EntityEditorFailure(failure?.messageKey ?? CommonKeys.unknownError);
  }

  void _continue(Object? result) {
    final saved = result as PartyRole;
    if (widget.cubit.kind == PartyKind.customer) {
      setState(() => _created = saved);
      unawaited(widget.cubit.loadChildren());
    } else {
      _finish(saved);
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

  void _back() {
    if (widget.cubit.state.busy) return;
    if (_created != null) {
      _finish(_created!);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(widget.cubit.kind == PartyKind.supplier
          ? PartiesRoutes.suppliers.name : PartiesRoutes.customers.name);
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<PartyDetailCubit, PartyDetailState>(
    bloc: widget.cubit,
    builder: (context, state) {
      if (_created != null) {
        return FormPageTemplate(
          titleKey: PartyKeys.addresses,
          onSave: _back,
          saveLabelKey: PartyKeys.finish,
          saveEnabled: !state.busy,
          saving: state.busy,
          child: Padding(
            padding: context.ui.padding.vertical(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state.writeFailure != null)
                  InlineBanner(messageKey: state.writeFailure!.messageKey,
                      variant: InlineBannerVariant.error),
                PartyChildrenSection(
                  cubit: widget.cubit, state: state, role: _created!,
                ),
              ],
            ),
          ),
        );
      }
      final newRole = widget.original == null;
      final title = newRole
          ? widget.cubit.kind == PartyKind.supplier
              ? PartyKeys.newSupplier : PartyKeys.newCustomer
          : PartyKeys.edit;
      return EntityEditor(config: EntityEditorConfig(
        titleKey: title,
        presentation: widget.newPage ? EntityEditorPresentation.page
            : EntityEditorPresentation.dialog,
        isEditing: !newRole,
        isDirty: () => _snapshot != _initial || _partial != null,
        changes: _changes,
        saving: state.busy,
        canSave: widget.cubit.access.write(widget.cubit.kind) &&
          (_partial == null || _reviewed && _partial!.serverParty != null),
        onSave: _save,
        onSuccess: widget.newPage ? _continue : null,
        onPageCancel: widget.newPage ? _back : null,
        cancelLabelKey: widget.newPage ? PartyKeys.goList : CommonKeys.cancel,
        builder: (context, scope) => _body(state, scope),
      ));
    },
  );

  Widget _body(PartyDetailState state, EntityEditorScope scope) {
    final enabled = !scope.busy;
    void changed() {
      setState(() {});
      scope.changed();
      scope.clearFailure();
    }
    return FormSection(children: [
        if (_partial != null) ...[
          const InlineBanner(messageKey: PartyKeys.partialReview,
              variant: InlineBannerVariant.warning),
          if (_partial!.serverParty != null) ...[
            AppText.raw(_partial!.serverParty!.draft.name),
            if (_partial!.serverRole?.draft.code != null)
              AppText.raw(_partial!.serverRole!.draft.code!),
            AppButton(PartyKeys.acknowledge,
              onPressed: state.busy ? null :
                  () { setState(() => _reviewed = true); scope.changed(); }),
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
                    scope.changed();
                  }) : null),
                AppButton(PartyKeys.existingParty,
                  variant: _existing ? AppButtonVariant.primary :
                      AppButtonVariant.outlined,
                  onPressed: enabled ? () => setState(() {
                    _existing = true;
                    scope.changed();
                  }) : null),
              ],
            ),
          if (_existing)
            PartyLookupField(
              label: PartyKeys.chooseParty, selected: _selectedParty,
              enabled: enabled,
              onChanged: (value) {
                _selectedParty = value;
                changed();
              },
            ),
        ],
        if (!_existing && _partial == null)
          PartyIdentityFields(
            fields: _fields,
            enabled: enabled && widget.cubit.access.manage &&
                (widget.original == null || widget.original!.party != null),
            onChanged: changed,
          ),
        context.ui.spacing.gap(AppSpacing.sm),
        PartyRoleFields(
          fields: _fields, kind: widget.cubit.kind, enabled: enabled,
          onChanged: changed,
        ),
        if (widget.newPage && widget.cubit.kind == PartyKind.customer)
          const AppText(PartyKeys.addressAfterSave),
      ],
    );
  }
}
