import 'package:accounting_software/app/features/admin/presentation/routing/admin_routes.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_routes.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_keys.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_list_cubit.dart';

const ownerCrudLabels = CrudLabels(
  edit: PartyKeys.edit, activate: PartyKeys.activate, deactivate: PartyKeys.deactivate,
  deactivateConfirmationTitle: PartyKeys.deactivate,
  deactivateConfirmationMessage: PartyKeys.confirmActive,
);

Widget ownerText(String? value) => value == null || value.isEmpty
    ? const AppText(OwnerKeys.unavailable) : AppText.raw(value);

Widget ownerType(PartyIdentity? party) => party == null
    ? const AppText(OwnerKeys.unavailable)
    : AppText(party.draft.type == PartyType.person ? PartyKeys.personType : PartyKeys.companyType);

AppBadge ownerStatus(Owner owner) => AppBadge(
  label: owner.draft.active ? PartyKeys.active : PartyKeys.inactive,
  tone: owner.draft.active ? AppBadgeTone.success : AppBadgeTone.neutral,
);

Widget ownerListRows(CrudDataContext<Owner, OwnerQuery, OwnerListCubit> data) =>
    CrudDataSection<Owner, OwnerQuery, OwnerListCubit>(
      data: data, labels: ownerCrudLabels, icon: AppIcons.customers,
      emptyTitleKey: OwnerKeys.empty, emptyDescriptionKey: PartyKeys.emptyDescription,
      noResultsTitleKey: PartyKeys.noResults, noResultsDescriptionKey: PartyKeys.emptyDescription,
      statusColumn: CrudStatusColumnConfig(
        labelKey: PartyKeys.status, isActive: (row) => row.draft.active,
        badgeBuilder: (_, row) => ownerStatus(row),
      ),
      columns: [
        DataTableColumn(labelKey: PartyKeys.partyName, sortKey: OwnerSort.name.name,
          priority: DataTableColumnPriority.primary, cellBuilder: (_, row) => ownerText(row.party?.draft.name)),
        DataTableColumn(labelKey: PartyKeys.phone, cellBuilder: (_, row) => ownerText(row.party?.draft.phone)),
        DataTableColumn(labelKey: PartyKeys.type, cellBuilder: (_, row) => ownerType(row.party)),
        DataTableColumn(labelKey: OwnerKeys.percentage, sortKey: OwnerSort.percentage.name,
          cellBuilder: (_, row) => ownerText(row.draft.percentage?.toString())),
      ],
      cardBuilder: (_, row) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ownerText(row.party?.draft.name), ownerStatus(row),
        ownerText(row.party?.draft.phone), ownerType(row.party),
        AppText(OwnerKeys.percentage), ownerText(row.draft.percentage?.toString()),
      ]),
      onRowTap: (row) {
        if (data.context case final context?) _details(context, data.cubit, row);
      },
      extraRowActions: (context, row) => [
        if (row.draft.active && data.cubit.access.can(AdminRoutes.permission))
          AppRowAction(
            icon: AppIcons.person,
            labelKey: AdminRoutes.grantLabel,
            onPressed: () => context.push(AdminRoutes.grant(row.draft.partyId, owner: true)),
          ),
        AppRowAction(icon: AppIcons.info, labelKey: PartyKeys.details,
          onPressed: () => _details(context, data.cubit, row)),
      ],
    );

Future<void> _details(BuildContext context, OwnerListCubit cubit, Owner row) async {
  await context.pushNamed(PartiesRoutes.ownerDetails.name, pathParameters: {'id': row.id.toString()});
  if (!cubit.isClosed) await cubit.refresh();
}

class OwnerBreadcrumb extends StatelessWidget {
  const OwnerBreadcrumb({super.key, this.detail = false, this.name});
  final bool detail;
  final String? name;
  @override
  Widget build(BuildContext context) => AppBreadcrumb(items: [
    AppBreadcrumbItem(label: NavKeys.parties, onTap: () => context.go(PartiesRoutes.overview.path)),
    AppBreadcrumbItem(label: OwnerKeys.title, onTap: detail ? () => context.go(PartiesRoutes.owners.path) : null),
    if (detail) if (name case final value?) AppBreadcrumbItem.text(label: value)
      else const AppBreadcrumbItem(label: PartyKeys.details),
  ]);
}
