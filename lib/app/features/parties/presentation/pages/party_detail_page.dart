import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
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
  Widget build(
    BuildContext context,
  ) => BlocBuilder<PartyDetailCubit, PartyDetailState>(
    builder: (context, state) {
      final cubit = context.read<PartyDetailCubit>();
      final role = state.role;
      final title = cubit.kind == PartyKind.customer
          ? PartyKeys.customers
          : PartyKeys.suppliers;
      return AppMoneyDisplayBatch(
        kind: AppMoneyBatchKind.book,
        amounts: [
          if (cubit.access.balancesRead)
            for (final row in state.balances) ...[row.debit, row.credit],
          if (cubit.access.manage && role?.draft.creditLimit != null)
            role!.draft.creditLimit!,
        ],
        child: DetailPageTemplate(
          titleKey: title,
          breadcrumb: PartyBreadcrumb(
            kind: cubit.kind,
            detail: true,
            name: role?.party?.draft.name,
            busy: state.busy,
          ),
          state: state.loading
              ? AppPageState.loading
              : state.failure != null
              ? AppPageState.error
              : role == null
              ? AppPageState.empty
              : AppPageState.content,
          errorKey: state.failure?.messageKey,
          onRetry: cubit.load,
          summary: state.writeFailure == null
              ? null
              : InlineBanner(
                  messageKey: state.writeFailure!.messageKey,
                  variant: InlineBannerVariant.error,
                  onDismiss: cubit.clearFailure,
                ),
          detailHeader: role == null
              ? null
              : AppDetailHeader(
                  titleKey: title,
                  identity: role.party == null
                      ? const AppText(PartyKeys.unavailableParty)
                      : AppText.raw(
                          role.party!.draft.name,
                          type: AppTextType.titleMedium,
                        ),
                  status: AppBadge(
                    label: role.active ? PartyKeys.active : PartyKeys.inactive,
                    tone: role.active
                        ? AppBadgeTone.success
                        : AppBadgeTone.neutral,
                  ),
                  actions: [
                    if (role.active &&
                        role.party?.active == true &&
                        FinanceRoutes.paymentBranch(
                              context.watch<AccessCubit?>(),
                            ) !=
                            null)
                      AppButton(
                        cubit.kind == PartyKind.customer
                            ? PartyKeys.collectCustomer
                            : PartyKeys.paySupplier,
                        icon: AppIcons.payment,
                        onPressed: state.busy
                            ? null
                            : () async {
                                await FinanceRoutes.launchPayment(
                                  context,
                                  customer: cubit.kind == PartyKind.customer,
                                  partyId: role.partyId,
                                );
                                if (!cubit.isClosed) await cubit.load();
                              },
                      ),
                    if (role.party != null &&
                        FinanceRoutes.canStatement(
                          context.read<AccessCubit?>(),
                        ))
                      AppButton(
                        FinanceRoutes.statementLabel,
                        icon: AppIcons.info,
                        onPressed: () async {
                          await context.push(
                            FinanceRoutes.statementPath(role.partyId),
                          );
                          if (!cubit.isClosed) await cubit.load();
                        },
                      ),
                    if (cubit.access.write(cubit.kind)) ...[
                      AppButton(
                        PartyKeys.edit,
                        icon: AppIcons.edit,
                        onPressed: state.busy
                            ? null
                            : () => _edit(context, cubit, role),
                      ),
                      AppButton(
                        role.active ? PartyKeys.deactivate : PartyKeys.activate,
                        variant: AppButtonVariant.outlined,
                        onPressed: state.busy
                            ? null
                            : () => _toggle(context, cubit, role),
                      ),
                    ],
                  ],
                ),
          sections: role == null ? const [] : _sections(cubit, state, role),
        ),
      );
    },
  );

  List<AppPageSection> _sections(
    PartyDetailCubit cubit,
    PartyDetailState state,
    PartyRole role,
  ) {
    final party = role.party?.draft;
    final supplier = cubit.kind == PartyKind.supplier;
    return [
      AppPageSection(
        titleKey: PartyKeys.baseInfo,
        children: [
          if (!cubit.access.write(cubit.kind))
            const AppBadge(label: PartyKeys.readOnly),
          if (party == null)
            const AppText(PartyKeys.unavailableParty)
          else
            AppDetailFields(
              fields: [
                AppDetailField(
                  PartyKeys.type,
                  AppText(
                    party.type == PartyType.person
                        ? PartyKeys.personType
                        : PartyKeys.companyType,
                  ),
                ),
                AppDetailField(PartyKeys.phone, _text(party.phone)),
                AppDetailField(PartyKeys.whatsapp, _text(party.whatsapp)),
                AppDetailField(PartyKeys.email, _text(party.email)),
                AppDetailField(PartyKeys.address, _text(party.address)),
              ],
            ),
        ],
      ),
      AppPageSection(
        titleKey: PartyKeys.roleInfo,
        children: [
          AppDetailFields(
            fields: [
              AppDetailField(PartyKeys.code, _text(role.draft.code)),
              if (supplier) ...[
                AppDetailField(PartyKeys.company, _text(role.draft.company)),
                AppDetailField(
                  PartyKeys.terms,
                  _text(role.draft.terms?.toString()),
                ),
                AppDetailField(
                  PartyKeys.defaultCurrency,
                  _text(role.currency?.label),
                ),
              ] else if (cubit.access.manage) ...[
                AppDetailField(
                  PartyKeys.credit,
                  switch (role.draft.creditLimit) {
                    final limit? => AppBatchedMoneyText(
                      money: limit,
                      currency: partyMoneyCurrency(limit, role.currency?.code),
                    ),
                    null => const AppText(CommonKeys.noValue),
                  },
                ),
                AppDetailField(PartyKeys.currency, _text(role.currency?.code)),
                AppDetailField(
                  PartyKeys.priceList,
                  _text(role.priceList?.label),
                ),
              ],
            ],
          ),
        ],
      ),
      if (cubit.access.balancesRead)
        AppPageSection(
          titleKey: PartyKeys.balance,
          children: [
            if (state.balanceFailure != null)
              InlineBanner(
                messageKey: state.balanceFailure!.messageKey,
                variant: InlineBannerVariant.warning,
              ),
            PartyBalanceView(rows: state.balances, allowed: true, detail: true),
            if (state.balances.isEmpty) const AppText(PartyKeys.noBalance),
          ],
        ),
      AppPageSection(
        titleKey: supplier ? PartyKeys.notes : PartyKeys.addresses,
        children: [
          PartyChildrenSection(
            cubit: cubit,
            state: state,
            role: role,
            embedded: true,
          ),
        ],
      ),
    ];
  }

  Widget _text(String? value) => value == null || value.isEmpty
      ? const AppText(CommonKeys.noValue)
      : AppText.raw(value);

  Future<void> _edit(
    BuildContext context,
    PartyDetailCubit cubit,
    PartyRole role,
  ) async {
    cubit.clearFailure();
    await showAppFormDialog<PartyRole>(
      context,
      (_) => PartyRoleEditor(cubit: cubit, original: role),
    );
    if (!cubit.isClosed) await cubit.load();
  }

  Future<void> _toggle(
    BuildContext context,
    PartyDetailCubit cubit,
    PartyRole role,
  ) async {
    final confirm = await showConfirmDialog(
      context,
      titleKey: role.active ? PartyKeys.deactivate : PartyKeys.activate,
      messageKey: PartyKeys.confirmActive,
      severity: ConfirmDialogSeverity.warning,
    );
    if (!confirm || !context.mounted || cubit.isClosed) return;
    await cubit.toggleActive();
  }
}
