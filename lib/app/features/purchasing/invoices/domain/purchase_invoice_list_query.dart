import 'package:equatable/equatable.dart';

import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';

enum PurchaseInvoiceSortField {
  invoiceDate('invoice_date'),
  dueDate('due_date'),
  invoiceNumber('invoice_number'),
  totalAmount('total_amount');

  const PurchaseInvoiceSortField(this.column);

  final String column;
}

class PurchaseInvoiceListQuery extends Equatable
    implements PagedQuery<PurchaseInvoiceListQuery> {
  const PurchaseInvoiceListQuery({
    this.search = '',
    this.documentStatus,
    this.paymentStatus,
    this.supplierId,
    this.supplierName,
    this.branchId,
    this.dateFrom,
    this.dateTo,
    this.sort = const SortCriteria.single(
      PurchaseInvoiceSortField.invoiceDate,
      direction: SortDirection.descending,
    ),
    this.page = 1,
    this.pageSize = 25,
  });

  @override
  final String search;
  final PurchaseInvoiceStatus? documentStatus;
  final PurchaseInvoicePaymentStatus? paymentStatus;
  final int? supplierId;

  /// Display-only supplier label; the repository filters by [supplierId].
  final String? supplierName;
  final int? branchId;
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final SortCriteria<PurchaseInvoiceSortField> sort;
  @override
  final int page;
  @override
  final int pageSize;

  @override
  bool get hasActiveFilters =>
      search.isNotEmpty ||
      documentStatus != null ||
      paymentStatus != null ||
      supplierId != null ||
      branchId != null ||
      dateFrom != null ||
      dateTo != null;

  @override
  PurchaseInvoiceListQuery withSearch(String value) =>
      copyWith(search: value, page: 1);

  @override
  PurchaseInvoiceListQuery withPage(int value) => copyWith(page: value);

  @override
  PurchaseInvoiceListQuery cleared() =>
      PurchaseInvoiceListQuery(pageSize: pageSize, sort: sort);

  PurchaseInvoiceListQuery withSort(
    SortCriteria<PurchaseInvoiceSortField> value,
  ) => copyWith(sort: value, page: 1);

  PurchaseInvoiceListQuery copyWith({
    String? search,
    PurchaseInvoiceStatus? documentStatus,
    bool clearDocumentStatus = false,
    PurchaseInvoicePaymentStatus? paymentStatus,
    bool clearPaymentStatus = false,
    int? supplierId,
    String? supplierName,
    bool clearSupplier = false,
    int? branchId,
    bool clearBranch = false,
    DateTime? dateFrom,
    bool clearDateFrom = false,
    DateTime? dateTo,
    bool clearDateTo = false,
    SortCriteria<PurchaseInvoiceSortField>? sort,
    int? page,
    int? pageSize,
  }) => PurchaseInvoiceListQuery(
    search: search ?? this.search,
    documentStatus: clearDocumentStatus
        ? null
        : documentStatus ?? this.documentStatus,
    paymentStatus: clearPaymentStatus
        ? null
        : paymentStatus ?? this.paymentStatus,
    supplierId: clearSupplier ? null : supplierId ?? this.supplierId,
    supplierName: clearSupplier
        ? null
        : supplierName ?? this.supplierName,
    branchId: clearBranch ? null : branchId ?? this.branchId,
    dateFrom: clearDateFrom ? null : dateFrom ?? this.dateFrom,
    dateTo: clearDateTo ? null : dateTo ?? this.dateTo,
    sort: sort ?? this.sort,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );

  @override
  List<Object?> get props => [
    search,
    documentStatus,
    paymentStatus,
    supplierId,
    supplierName,
    branchId,
    dateFrom,
    dateTo,
    sort,
    page,
    pageSize,
  ];
}
