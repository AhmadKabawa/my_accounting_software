import 'package:accounting_software/app/features/parties/owners/domain/owner_movement.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_payment_screen.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_payment_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_access.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_detail_cubit.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_editor.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_history.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_keys.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_list_rows.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';

class OwnerDetailPage extends StatelessWidget {
  const OwnerDetailPage({super.key, this.accountLink});
  final Widget? Function(int partyId)? accountLink;

  @override
  Widget build(BuildContext context) => BlocBuilder<OwnerDetailCubit, OwnerDetailState>(
    builder: (context, state) {
      context.watch<AccessCubit>();
      final cubit = context.read<OwnerDetailCubit>();
      final owner = state.owner;
      final party = owner?.party;
      final account = owner != null && owner.draft.active ? accountLink?.call(owner.draft.partyId) : null;
      return DetailPageTemplate(titleKey: OwnerKeys.title,
        breadcrumb: OwnerBreadcrumb(detail: true, name: party?.draft.name),
        state: state.loading ? AppPageState.loading : state.failure != null
          ? AppPageState.error : owner == null ? AppPageState.empty : AppPageState.content,
        errorKey: state.failure?.messageKey, onRetry: cubit.load,
        detailHeader: owner == null ? null : AppDetailHeader(
          titleKey: OwnerKeys.title,
          identity: ownerText(party?.draft.name),
          status: ownerStatus(owner),
          amount: AppDetailFields(fields: [
            AppDetailField(OwnerKeys.percentage, ownerText(owner.draft.percentage?.toString())),
          ]),
          actions: [
            if (OwnerPaymentCubit.canStart(cubit.access, owner))
              for (final kind in OwnerMovementKind.values)
                AppButton(ownerPaymentKind(kind), icon: AppIcons.payment, onPressed: () async {
                  await showOwnerPayment(context, cubit.access, owner, kind);
                  if (!cubit.isClosed) await cubit.load();
                }),
            if (OwnerAccess.canWrite(cubit.access))
              AppButton(PartyKeys.edit, icon: AppIcons.edit, onPressed: () async {
                await showOwnerEditor(context, cubit.repository, cubit.access, original: owner);
                if (!cubit.isClosed) await cubit.load();
              }),
          ],
        ),
        sections: owner == null ? [] : [
          AppPageSection(titleKey: PartyKeys.baseInfo, children: [
            AppDetailFields(fields: [
              AppDetailField(PartyKeys.phone, ownerText(party?.draft.phone)),
              AppDetailField(PartyKeys.email, ownerText(party?.draft.email)),
              AppDetailField(PartyKeys.address, ownerText(party?.draft.address)),
              AppDetailField(PartyKeys.type, ownerType(party)),
            ]),
          ]),
          if (account != null) AppPageSection(children: [account]),
          AppPageSection(titleKey: OwnerKeys.history, children: [
            OwnerHistory(key: ValueKey(owner.id), state: state, cubit: cubit),
          ]),
        ],
      );
    },
  );
}
