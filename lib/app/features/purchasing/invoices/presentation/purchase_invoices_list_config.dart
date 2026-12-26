import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_access.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_list_query.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoices_list_cubit.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/routing/purchase_invoices_routes.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/purchase_invoice_values.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/purchase_invoice_counts.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/purchase_invoice_filters.dart';

AppKey _sortLabel(PurchaseInvoiceSortField field) => switch (field) {
  PurchaseInvoiceSortField.invoiceDate => PurchasingInvoiceKeys.invoiceDate,
  PurchaseInvoiceSortField.dueDate => PurchasingInvoiceKeys.dueDate,
  PurchaseInvoiceSortField.invoiceNumber => PurchasingInvoiceKeys.invoiceNumber,
  PurchaseInvoiceSortField.totalAmount => PurchasingInvoiceKeys.total,
};

SortDirection _direction(bool ascending) =>
    ascending ? SortDirection.ascending : SortDirection.descending;

final purchaseInvoicesListConfig =
    CrudListConfig<
      PurchaseInvoice,
      PurchaseInvoiceListQuery,
      PurchaseInvoicesListCubit,
      PurchaseInvoicesListEffect
    >(
      screenId: 'purchasing.invoices',
      titleKey: PurchasingInvoiceKeys.title,
      manageAccess: PurchaseInvoiceAccess.viewPermission,
      searchHintKey: PurchasingInvoiceKeys.search,
      addLabelKey: PurchasingInvoiceKeys.add,
      addEnabled: (_) {
        final access = sl<AccessCubit>();
        return access.can(PurchaseInvoiceAccess.createPermission) &&
            access.can(PurchaseInvoiceAccess.costsPermission);
      },
      onAdd: (context) => context.go(PurchaseInvoicesRoutes.create.path),
      createCubit: () => sl<PurchaseInvoicesListCubit>(),
      rowId: (invoice) => invoice.id,
      itemLabel: (invoice) => invoice.invoiceNumber ?? invoice.id.toString(),
      capabilities: const CrudCapabilities(
        showRowActions: false,
        duplicate: false,
        bulkSelection: false,
      ),
      viewModes: const [AppViewMode.table, AppViewMode.cards],
      sort: CrudSortConfig<PurchaseInvoiceListQuery, PurchaseInvoicesListCubit>(
        options: [
          for (final field in PurchaseInvoiceSortField.values)
            FilterBarSortOption(key: field.name, label: _sortLabel(field)),
        ],
        current: (query) => [
          for (final criterion in query.sort.criteria)
            FilterBarSort(criterion.field.name, criterion.ascending),
        ],
        tableKey: (query) => query.sort.criteria.firstOrNull?.field.name,
        tableAscending: (query) =>
            query.sort.criteria.firstOrNull?.ascending ?? false,
        apply: (cubit, sorts) => cubit.setSort(
          SortCriteria.of([
            for (final sort in sorts)
              SortCriterion(
                PurchaseInvoiceSortField.values.byName(sort.key),
                _direction(sort.ascending),
              ),
          ]),
        ),
        applyTable: (cubit, sort) => cubit.setSort(
          cubit.state.query.sort.promote(
            PurchaseInvoiceSortField.values.byName(sort.key),
            _direction(sort.ascending),
          ),
        ),
      ),
      statsBuilder: purchaseInvoiceCounts,
      filterControls: purchaseInvoiceFilters,
      activeFilters: purchaseInvoiceActiveFilters,
      breadcrumb: (_) => const AppBreadcrumb(
        items: [AppBreadcrumbItem(label: PurchasingInvoiceKeys.title)],
      ),
      onPageSizeChanged: (cubit, size) => cubit.setPageSize(size),
      dataSection: (data) => AppMoneyDisplayBatch(
        kind: AppMoneyBatchKind.book,
        amounts: [
          for (final row in data.rows)
            if (row.isDraft) row.total,
        ],
        child:
            CrudDataSection<
              PurchaseInvoice,
              PurchaseInvoiceListQuery,
              PurchaseInvoicesListCubit
            >(
              data: data,
              columns: [
                DataTableColumn<PurchaseInvoice>(
                  labelKey: PurchasingInvoiceKeys.systemId,
                  priority: DataTableColumnPriority.primary,
                  cellBuilder: (_, row) => AppText.raw(row.id.toString()),
                ),
                DataTableColumn<PurchaseInvoice>(
                  labelKey: PurchasingInvoiceKeys.invoiceNumber,
                  sortKey: PurchaseInvoiceSortField.invoiceNumber.name,
                  cellBuilder: (_, row) =>
                      ValueOrDash(value: row.invoiceNumber),
                ),
                DataTableColumn<PurchaseInvoice>(
                  labelKey: PurchasingInvoiceKeys.supplier,
                  cellBuilder: (_, row) => ValueOrDash(value: row.supplierName),
                ),
                DataTableColumn<PurchaseInvoice>(
                  labelKey: PurchasingInvoiceKeys.invoiceDate,
                  sortKey: PurchaseInvoiceSortField.invoiceDate.name,
                  cellBuilder: (_, row) =>
                      AppDateText(value: row.invoiceDate, dateOnly: true),
                ),
                DataTableColumn<PurchaseInvoice>(
                  labelKey: PurchasingInvoiceKeys.documentState,
                  cellBuilder: (_, row) => PurchaseDocumentBadge(row.status),
                ),
                DataTableColumn<PurchaseInvoice>(
                  labelKey: PurchasingInvoiceKeys.paymentState,
                  cellBuilder: (_, row) =>
                      PurchasePaymentBadge(row.paymentStatus),
                ),
                DataTableColumn<PurchaseInvoice>(
                  labelKey: PurchasingInvoiceKeys.total,
                  sortKey: PurchaseInvoiceSortField.totalAmount.name,
                  numeric: true,
                  cellBuilder: (_, row) => PurchaseListTotalText(row),
                ),
              ],
              labels: const CrudLabels(edit: PurchasingInvoiceKeys.readDetails),
              cardBuilder: (BuildContext context, PurchaseInvoice row) =>
                  AppCard(
                    onTap: () =>
                        context.push(PurchaseInvoicesRoutes.detailPath(row.id)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText.raw(row.invoiceNumber ?? row.id.toString()),
                        ValueOrDash(value: row.supplierName),
                        AppDateText(value: row.invoiceDate, dateOnly: true),
                        Wrap(
                          spacing: context.ui.spacing.sm,
                          runSpacing: context.ui.spacing.xs,
                          children: [
                            PurchaseDocumentBadge(row.status),
                            PurchasePaymentBadge(row.paymentStatus),
                          ],
                        ),
                        PurchaseListTotalText(row),
                      ],
                    ),
                  ),
              icon: AppIcons.purchase,
              emptyTitleKey: PurchasingInvoiceKeys.noResults,
              emptyDescriptionKey: PurchasingInvoiceKeys.emptyDescription,
              noResultsTitleKey: PurchasingInvoiceKeys.noResults,
              noResultsDescriptionKey: PurchasingInvoiceKeys.emptyDescription,
              onRowTap: (PurchaseInvoice row) =>
                  data.context!.push(PurchaseInvoicesRoutes.detailPath(row.id)),
            ),
      ),
    );
