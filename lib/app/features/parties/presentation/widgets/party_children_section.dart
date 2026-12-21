import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_pagination_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/domain/party_children.dart';
import 'package:accounting_software/app/features/parties/presentation/dialogs/address_editor.dart';
import 'package:accounting_software/app/features/parties/presentation/dialogs/supplier_note_editor.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_state.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';

class PartyChildrenSection extends StatelessWidget {
  const PartyChildrenSection({
    super.key, required this.cubit, required this.state, required this.role, this.embedded = false,
  });
  final PartyDetailCubit cubit;
  final PartyDetailState state;
  final PartyRole role;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final customer = cubit.kind == PartyKind.customer;
    final content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!embedded) AppText(customer ? PartyKeys.addresses : PartyKeys.notes,
              type: AppTextType.titleMedium),
          if (customer ? cubit.access.manage : cubit.access.notesWrite)
            Align(alignment: AlignmentDirectional.centerEnd,
              child: AppIconButton(
                AppIcons.add,
                tooltipKey: customer ? PartyKeys.addAddress : PartyKeys.addNote,
                onPressed: state.busy ? null : () => customer
                    ? _address(context) : _note(context),
              ),
            ),
          if (!customer && cubit.access.notesRead)
            ListStatsBar<String>(
              selected: state.noteStatus == null ? 'all' : state.noteStatus!.name,
              loading: state.noteCountsLoading,
              onSelected: (key) => cubit.loadChildren(
                status: key == 'all' ? null : SupplierNoteStatus.values.byName(key),
                changeStatus: true,
              ),
              items: [
                StatItem(labelKey: PartyKeys.all, value: state.noteCounts['all']?.toString(),
                  icon: AppIcons.info, tone: AppBadgeTone.info, filter: 'all'),
                StatItem(labelKey: PartyKeys.open, value: state.noteCounts['open']?.toString(),
                  icon: AppIcons.info, tone: AppBadgeTone.neutral, filter: 'open'),
                StatItem(labelKey: PartyKeys.resolved, value: state.noteCounts['resolved']?.toString(),
                  icon: AppIcons.success, tone: AppBadgeTone.success, filter: 'resolved'),
              ],
            ),
          context.ui.spacing.gap(AppSpacing.md),
          if (state.childrenLoading && state.addresses == null)
            const AppSkeleton.card()
          else if (state.childrenFailure != null && state.addresses == null) ...[
            InlineBanner(messageKey: state.childrenFailure!.messageKey,
                variant: InlineBannerVariant.error),
            AppButton(CommonKeys.retry,
                onPressed: () => cubit.loadChildren(page: state.childPage)),
          ] else if (customer) ...[
            if (state.addresses?.items.isNotEmpty != true)
              const AppText(PartyKeys.noAddresses),
            for (final row in state.addresses?.items ?? <CustomerAddress>[])
              _addressCard(context, row),
            if (state.childrenFailure != null)
              InlineBanner(messageKey: state.childrenFailure!.messageKey,
                  variant: InlineBannerVariant.error),
            if (state.addresses?.hasNextPage == true)
              Align(alignment: AlignmentDirectional.center,
                child: AppButton(CatalogUiKeys.loadMore,
                  variant: AppButtonVariant.text,
                  isLoading: state.childrenLoading,
                  onPressed: state.busy || state.childrenLoading ? null
                      : cubit.loadMoreAddresses)),

          ] else ...[
            if (state.notes?.items.isNotEmpty != true)
              const AppText(PartyKeys.noNotes),
            for (final row in state.notes?.items ?? <SupplierNote>[])
              _noteCard(context, row),
            if (state.notes != null) _pagination(state.notes!),
          ],
        ],
      );
    return embedded ? content : AppCard(child: content);
  }

  Widget _pagination<T>(PaginatedResult<T> rows) => AppPaginationBar(
    page: rows.currentPage,
    pageSize: state.childPageSize,
    totalCount: rows.totalCount,
    shownCount: rows.items.length,
    onPageChanged: state.busy ? null : (page) => cubit.loadChildren(page: page),
    onPageSizeChanged: state.busy ? null : (size) => cubit.loadChildren(pageSize: size),
  );

  Widget _addressCard(BuildContext context, CustomerAddress row) => Padding(
    padding: context.ui.padding.vertical(AppSpacing.xs),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(
          spacing: context.ui.spacing.xs,
          children: [
            if (row.draft.label != null) AppText.raw(row.draft.label!),
            if (row.draft.isDefault)
              const AppBadge(label: PartyKeys.defaultAddress),
          ],
        ),
        AppText.raw(row.draft.address),
        if (row.draft.city != null) AppText.raw(row.draft.city!),
        if (row.draft.phone != null) AppText.raw(row.draft.phone!),
      ])),
      if (cubit.access.manage)
        AppIconButton(AppIcons.edit, tooltipKey: PartyKeys.edit,
          onPressed: state.busy ? null : () => _address(context, row)),
    ]),
  );

  Widget _noteCard(BuildContext context, SupplierNote row) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: context.ui.spacing.xs,
          children: [
            AppText(noteTypeKey(row.draft.type)),
            AppBadge(
              label: row.status == SupplierNoteStatus.open
                  ? PartyKeys.open : PartyKeys.resolved,
              tone: row.status == SupplierNoteStatus.open
                  ? AppBadgeTone.neutral : AppBadgeTone.success,
            ),
            if (cubit.access.notesWrite)
              AppRowActions(primary: [
                AppRowAction(icon: AppIcons.edit, labelKey: PartyKeys.edit,
                  onPressed: state.busy ? null : () => _note(context, row)),
                AppRowAction(
                  icon: row.status == SupplierNoteStatus.open
                      ? AppIcons.check : AppIcons.restartAlt,
                  labelKey: row.status == SupplierNoteStatus.open
                      ? PartyKeys.resolve : PartyKeys.reopen,
                  onPressed: state.busy ? null : () => cubit.noteStatus(row),
                ),
              ]),
          ],
        ),
        AppText.raw(row.draft.note),
        if (row.invoice != null)
          AppText.raw(row.invoice!.label)
        else if (row.draft.invoiceId != null)
          const AppText(PartyKeys.unknownReference),
        const AppText(PartyKeys.createdAt),
        AppText.raw(row.createdAt.toLocal().toString()),
        if (row.resolvedAt != null) ...[
          const AppText(PartyKeys.resolvedAt),
          AppText.raw(row.resolvedAt!.toLocal().toString()),
        ],
      ],
    ),
  );

  Future<void> _address(BuildContext context, [CustomerAddress? row]) async {
    cubit.clearFailure();
    await showAppFormDialog<CustomerAddress>(
      context, (_) => AddressEditor(cubit: cubit, row: row),
    );
  }

  Future<void> _note(BuildContext context, [SupplierNote? row]) async {
    cubit.clearFailure();
    await showAppFormDialog<SupplierNote>(
      context, (_) => SupplierNoteEditor(
        cubit: cubit, row: row, supplierId: role.id,
      ),
    );
  }
}
