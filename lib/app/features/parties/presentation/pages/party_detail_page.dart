import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_state.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_routes.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_balance_view.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_children_section.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_role_editor.dart';

class PartyDetailPage extends StatelessWidget {
  const PartyDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PartyDetailCubit>();
    return Scaffold(
      body: SafeArea(
        child: FormPageTemplate(
          titleKey: cubit.kind == PartyKind.supplier
              ? PartyKeys.suppliers : PartyKeys.customers,
          child: BlocBuilder<PartyDetailCubit, PartyDetailState>(
            builder: (context, state) => Padding(
              padding: context.ui.padding.vertical(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppButton(
                    PartyKeys.goList, icon: AppIcons.back,
                    variant: AppButtonVariant.outlined,
                    onPressed: state.busy ? null : () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.goNamed(cubit.kind == PartyKind.supplier
                            ? PartiesRoutes.suppliers.name
                            : PartiesRoutes.customers.name);
                      }
                    },
                  ),
                  if (state.writeFailure != null)
                    InlineBanner(messageKey: state.writeFailure!.messageKey,
                        variant: InlineBannerVariant.error,
                        onDismiss: cubit.clearFailure),
                  if (state.loading)
                    const AppSkeleton.card()
                  else if (state.failure != null) ...[
                    InlineBanner(messageKey: state.failure!.messageKey,
                        variant: InlineBannerVariant.error),
                    AppButton(CommonKeys.retry, onPressed: cubit.load),
                  ] else if (state.role != null) ...[
                    _header(context, cubit, state, state.role!),
                    context.ui.spacing.gap(AppSpacing.md),
                    PartyChildrenSection(
                      cubit: cubit, state: state, role: state.role!,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(
    BuildContext context, PartyDetailCubit cubit,
    PartyDetailState state, PartyRole role,
  ) {
    final write = cubit.access.write(cubit.kind);
    final supplier = role.draft.kind == PartyKind.supplier;
    final party = role.party?.draft;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (party == null)
            const AppText(PartyKeys.unavailableParty)
          else
            AppText.raw(party.name, type: AppTextType.titleLarge),
          Wrap(
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.xs,
            children: [
              AppBadge(label: role.active ? PartyKeys.active : PartyKeys.inactive,
                  tone: role.active ? AppBadgeTone.success : AppBadgeTone.neutral),
              if (!write) const AppBadge(label: PartyKeys.readOnly),
              if (write) ...[
                AppButton(PartyKeys.edit, icon: AppIcons.edit,
                  onPressed: state.busy ? null :
                      () => _edit(context, cubit, role)),
                AppButton(
                  role.active ? PartyKeys.deactivate : PartyKeys.activate,
                  variant: AppButtonVariant.outlined,
                  onPressed: state.busy ? null :
                      () => _toggle(context, cubit, role),
                ),
              ],
            ],
          ),
          if (party != null) ...[
            const AppText(PartyKeys.type),
            AppText(party.type == PartyType.person
                ? PartyKeys.personType : PartyKeys.companyType),
            _field(PartyKeys.phone, party.phone),
            _field(PartyKeys.whatsapp, party.whatsapp),
            _field(PartyKeys.email, party.email),
            _field(PartyKeys.address, party.address),
          ],
          _field(PartyKeys.code, role.draft.code),
          if (supplier) ...[
            _field(PartyKeys.company, role.draft.company),
            _field(PartyKeys.terms, role.draft.terms?.toString()),
            _field(PartyKeys.defaultCurrency, role.currency?.label),
          ] else if (cubit.access.manage) ...[
            _field(PartyKeys.credit, role.draft.creditLimit?.toPlainString()),
            _field(PartyKeys.currency, role.currency?.code),
            _field(PartyKeys.priceList, role.priceList?.label),
          ],
          context.ui.spacing.gap(AppSpacing.md),
          const AppText(PartyKeys.balance, type: AppTextType.titleMedium),
          if (state.balanceFailure != null)
            InlineBanner(messageKey: state.balanceFailure!.messageKey,
                variant: InlineBannerVariant.warning),
          PartyBalanceView(
            rows: state.balances, allowed: cubit.access.balancesRead,
            detail: true,
          ),
          if (cubit.access.balancesRead && state.balances.isEmpty)
            const AppText(PartyKeys.noBalance),
        ],
      ),
    );
  }

  Widget _field(PartyKeys label, String? value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText(label, type: AppTextType.bodySmall),
      if (value != null && value.isNotEmpty)
        AppText.raw(value)
      else
        const AppText(CommonKeys.noValue),
    ],
  );

  Future<void> _edit(
    BuildContext context, PartyDetailCubit cubit, PartyRole role,
  ) async {
    cubit.clearFailure();
    final saved = await showAppFormDialog<PartyRole>(
      context, (_) => PartyRoleEditor(cubit: cubit, original: role),
    );
    if (saved != null && !cubit.isClosed) await cubit.load();
  }

  Future<void> _toggle(
    BuildContext context, PartyDetailCubit cubit, PartyRole role,
  ) async {
    final confirm = await showConfirmDialog(
      context, titleKey: role.active ? PartyKeys.deactivate : PartyKeys.activate,
      messageKey: PartyKeys.confirmActive,
      severity: ConfirmDialogSeverity.warning,
    );
    if (!confirm || !context.mounted || cubit.isClosed) return;
    await cubit.toggleActive();
  }
}
