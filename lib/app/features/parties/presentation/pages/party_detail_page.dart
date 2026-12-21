import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_state.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_breadcrumb.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_balance_view.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_children_section.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_role_editor.dart';

class PartyDetailPage extends StatelessWidget {
  const PartyDetailPage({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<PartyDetailCubit, PartyDetailState>(
    builder: (context, state) {
      final cubit = context.read<PartyDetailCubit>();
      final role = state.role;
      final title = cubit.kind == PartyKind.customer
          ? PartyKeys.customers : PartyKeys.suppliers;
      return DetailPageTemplate(
        titleKey: title,
        breadcrumb: PartyBreadcrumb(kind: cubit.kind, detail: true,
          name: role?.party?.draft.name, busy: state.busy),
        state: state.loading ? AppPageState.loading
          : state.failure != null ? AppPageState.error
          : role == null ? AppPageState.empty : AppPageState.content,
        errorKey: state.failure?.messageKey,
        onRetry: cubit.load,
        summary: role == null ? null : _summary(cubit, state, role),
        actions: [
          if (role != null && cubit.access.write(cubit.kind)) ...[
            AppButton(PartyKeys.edit, icon: AppIcons.edit,
              onPressed: state.busy ? null : () => _edit(context, cubit, role)),
            AppButton(role.active ? PartyKeys.deactivate : PartyKeys.activate,
              variant: AppButtonVariant.outlined,
              onPressed: state.busy ? null : () => _toggle(context, cubit, role)),
          ],
        ],
        sections: role == null ? const [] : _sections(context, cubit, state, role),
      );
    },
  );

  Widget _summary(PartyDetailCubit cubit, PartyDetailState state, PartyRole role) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (role.party case final party?)
        AppText.raw(party.draft.name, type: AppTextType.titleLarge)
      else
        const AppText(PartyKeys.unavailableParty),
      AppBadge(label: role.active ? PartyKeys.active : PartyKeys.inactive,
        tone: role.active ? AppBadgeTone.success : AppBadgeTone.neutral),
      if (!cubit.access.write(cubit.kind)) const AppBadge(label: PartyKeys.readOnly),
      if (state.writeFailure != null)
        InlineBanner(messageKey: state.writeFailure!.messageKey,
          variant: InlineBannerVariant.error, onDismiss: cubit.clearFailure),
    ],
  );

  List<AppPageSection> _sections(BuildContext context, PartyDetailCubit cubit,
      PartyDetailState state, PartyRole role) {
    final party = role.party?.draft;
    final supplier = cubit.kind == PartyKind.supplier;
    return [
      AppPageSection(titleKey: PartyKeys.baseInfo, children: [
        if (party == null)
          const AppText(PartyKeys.unavailableParty)
        else
          _values(context, [
            _field(PartyKeys.type, AppText(party.type == PartyType.person
                ? PartyKeys.personType : PartyKeys.companyType)),
            _field(PartyKeys.phone, _text(party.phone)),
            _field(PartyKeys.whatsapp, _text(party.whatsapp)),
            _field(PartyKeys.email, _text(party.email)),
            _field(PartyKeys.address, _text(party.address)),
          ]),
      ]),
      AppPageSection(titleKey: PartyKeys.roleInfo, children: [
        _values(context, [
          _field(PartyKeys.code, _text(role.draft.code)),
          if (supplier) ...[
            _field(PartyKeys.company, _text(role.draft.company)),
            _field(PartyKeys.terms, _text(role.draft.terms?.toString())),
            _field(PartyKeys.defaultCurrency, _text(role.currency?.label)),
          ] else if (cubit.access.manage) ...[
            _field(PartyKeys.credit, _text(role.draft.creditLimit?.toPlainString())),
            _field(PartyKeys.currency, _text(role.currency?.code)),
            _field(PartyKeys.priceList, _text(role.priceList?.label)),
          ],
        ]),
      ]),
      if (cubit.access.balancesRead)
        AppPageSection(titleKey: PartyKeys.balance, children: [
          if (state.balanceFailure != null)
            InlineBanner(messageKey: state.balanceFailure!.messageKey,
              variant: InlineBannerVariant.warning),
          PartyBalanceView(rows: state.balances, allowed: true, detail: true),
          if (state.balances.isEmpty) const AppText(PartyKeys.noBalance),
        ]),
      AppPageSection(titleKey: supplier ? PartyKeys.notes : PartyKeys.addresses,
        children: [PartyChildrenSection(cubit: cubit, state: state, role: role,
          embedded: true)]),
    ];
  }

  Widget _values(BuildContext context, List<Widget> children) => Wrap(
    spacing: context.ui.spacing.lg,
    runSpacing: context.ui.spacing.md,
    children: [
      for (final child in children)
        ConstrainedBox(
          constraints: BoxConstraints(minWidth: AppComponentSize.fieldMediumWidth.of(context)),
          child: child,
        ),
    ],
  );

  Widget _field(PartyKeys label, Widget value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [AppText(label, type: AppTextType.labelMedium), value],
  );

  Widget _text(String? value) => value == null || value.isEmpty
      ? const AppText(CommonKeys.noValue) : AppText.raw(value);

  Future<void> _edit(BuildContext context, PartyDetailCubit cubit, PartyRole role) async {
    cubit.clearFailure();
    final saved = await showAppFormDialog<PartyRole>(
      context, (_) => PartyRoleEditor(cubit: cubit, original: role),
    );
    if (saved != null && !cubit.isClosed) await cubit.load();
  }

  Future<void> _toggle(BuildContext context, PartyDetailCubit cubit, PartyRole role) async {
    final confirm = await showConfirmDialog(context,
      titleKey: role.active ? PartyKeys.deactivate : PartyKeys.activate,
      messageKey: PartyKeys.confirmActive, severity: ConfirmDialogSeverity.warning);
    if (!confirm || !context.mounted || cubit.isClosed) return;
    await cubit.toggleActive();
  }
}
