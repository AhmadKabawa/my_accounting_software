import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

enum PaymentVoucherTypeFilter { all, supplierPayment, customerReceipt, refund, ownerWithdrawal, ownerContribution }

enum PaymentVoucherSort { date, reference, status, type }

enum PaymentVoucherStatusFilter { all, draft, posted, reversed, cancelled }

class PaymentVoucherListQuery implements PagedQuery<PaymentVoucherListQuery> {
  const PaymentVoucherListQuery({
    this.search = '',
    this.type = PaymentVoucherTypeFilter.all,
    this.status = PaymentVoucherStatusFilter.all,
    this.partyId,
    this.branchId,
    this.financialAccountId,
    this.dateFrom,
    this.dateTo,
    this.sort = PaymentVoucherSort.date,
    this.ascending = false,
    this.page = 1,
    this.pageSize = 25,
  });
  @override
  final String search;
  final PaymentVoucherTypeFilter type;
  final PaymentVoucherStatusFilter status;
  final int? partyId;
  final int? branchId;
  final int? financialAccountId;
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final PaymentVoucherSort sort;
  final bool ascending;
  @override
  final int page;
  @override
  final int pageSize;
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty ||
      type != PaymentVoucherTypeFilter.all ||
      status != PaymentVoucherStatusFilter.all ||
      partyId != null ||
      branchId != null ||
      financialAccountId != null ||
      dateFrom != null ||
      dateTo != null;
  @override
  PaymentVoucherListQuery withSearch(String v) => copyWith(search: v, page: 1);
  @override
  PaymentVoucherListQuery withPage(int v) => copyWith(page: v);
  @override
  PaymentVoucherListQuery cleared() =>
      PaymentVoucherListQuery(pageSize: pageSize);
  PaymentVoucherListQuery copyWith({
    String? search,
    PaymentVoucherTypeFilter? type,
    PaymentVoucherStatusFilter? status,
    int? partyId,
    bool clearParty = false,
    int? branchId,
    bool clearBranch = false,
    int? financialAccountId,
    bool clearAccount = false,
    DateTime? dateFrom,
    bool clearDateFrom = false,
    DateTime? dateTo,
    bool clearDateTo = false,
    PaymentVoucherSort? sort,
    bool? ascending,
    int? page,
    int? pageSize,
  }) => PaymentVoucherListQuery(
    search: search ?? this.search,
    type: type ?? this.type,
    status: status ?? this.status,
    partyId: clearParty ? null : partyId ?? this.partyId,
    branchId: clearBranch ? null : branchId ?? this.branchId,
    financialAccountId: clearAccount
        ? null
        : financialAccountId ?? this.financialAccountId,
    dateFrom: clearDateFrom ? null : dateFrom ?? this.dateFrom,
    dateTo: clearDateTo ? null : dateTo ?? this.dateTo,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );
}
