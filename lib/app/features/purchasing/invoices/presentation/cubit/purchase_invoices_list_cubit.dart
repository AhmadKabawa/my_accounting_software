import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/access/models/access_snapshot.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_access.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_list_query.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoices_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';

class PurchaseInvoicesListEffect {
  const PurchaseInvoicesListEffect(this.kind);

  final PagedMutationKind kind;
}

class PurchaseInvoicesListCubit
    extends
        PagedListCubit<
          PurchaseInvoice,
          PurchaseInvoiceListQuery,
          PurchaseInvoicesListEffect
        > {
  PurchaseInvoicesListCubit({
    required PurchaseInvoicesRepository repository,
    required FlashMessages flashMessages,
    required AccessSnapshot? Function() readAccess,
  }) : _repository = repository,
       _readAccess = readAccess,
       super(
         initialQuery: const PurchaseInvoiceListQuery(
           page: AppConfig.defaultPage,
           pageSize: AppConfig.defaultPageSize,
         ),
         flashMessages: flashMessages,
       );

  final PurchaseInvoicesRepository _repository;
  final AccessSnapshot? Function() _readAccess;

  @override
  Future<Either<Failure, PagedResult<PurchaseInvoice>>> fetch(
    PurchaseInvoiceListQuery query,
  ) {
    final access = _readAccess();
    final branch = query.branchId;
    if (!PurchaseInvoiceAccess.can(
          access,
          PurchaseInvoiceAccess.viewPermission,
        ) ||
        (branch != null && !PurchaseInvoiceAccess.canView(access, branch)) ||
        access!.viewableBranches.isEmpty) {
      return Future.value(const Left(PermissionFailure()));
    }
    return _repository.getInvoices(query);
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(PurchaseInvoice item) {
    final failure = beforeDelete(item);
    if (failure != null) return Future.value(Left(failure));
    return _repository.deleteDraft(item.id);
  }

  @override
  Failure? beforeDelete(PurchaseInvoice item) {
    if (!item.isDraft) {
      return const PermissionFailure(
        messageKey: PurchasingInvoiceKeys.noDeletePosted,
      );
    }
    if (!PurchaseInvoiceAccess.canOperate(
      _readAccess(),
      item.branchId,
      PurchaseInvoiceAccess.createPermission,
    )) {
      return const PermissionFailure();
    }
    return null;
  }

  @override
  AppKey get deletedMessageKey => PurchasingInvoiceKeys.deleted;

  @override
  PurchaseInvoicesListEffect buildMutationEffect(PagedMutationKind kind) =>
      PurchaseInvoicesListEffect(kind);

  Future<List<int?>> countByStatus(PurchaseInvoiceListQuery query) async {
    final access = _readAccess();
    final counts = await Future.wait([
      for (final status in PurchaseInvoiceStatus.values)
        fetch(
          query.copyWith(documentStatus: status, page: 1, pageSize: 1),
        ).then(
          (result) => result.fold(
            (_) => null,
            (page) => page.totalIsExact ? page.totalCount : null,
          ),
        ),
    ]);
    return !isClosed && _readAccess() == access
        ? counts
        : List<int?>.filled(3, null);
  }

  Future<void> setDocumentStatus(PurchaseInvoiceStatus? value) =>
      applyQueryAndLoad(
        state.query.copyWith(
          documentStatus: value,
          clearDocumentStatus: value == null,
          page: 1,
        ),
      );

  Future<void> setPaymentStatus(PurchaseInvoicePaymentStatus? value) =>
      applyQueryAndLoad(
        state.query.copyWith(
          paymentStatus: value,
          clearPaymentStatus: value == null,
          page: 1,
        ),
      );

  Future<void> setSupplier(int? value, {String? name}) => applyQueryAndLoad(
    state.query.copyWith(
      supplierId: value,
      supplierName: value == null ? null : name ?? value.toString(),
      clearSupplier: value == null,
      page: 1,
    ),
  );

  Future<void> setBranch(int? value) => applyQueryAndLoad(
    state.query.copyWith(branchId: value, clearBranch: value == null, page: 1),
  );

  Future<void> setDates({DateTime? from, DateTime? to}) => applyQueryAndLoad(
    state.query.copyWith(
      dateFrom: from,
      clearDateFrom: from == null,
      dateTo: to,
      clearDateTo: to == null,
      page: 1,
    ),
  );

  Future<void> setPageSize(int value) => applyQueryAndLoad(
    state.query.copyWith(pageSize: AppConfig.resolvePageSize(value), page: 1),
  );

  Future<void> setSort(SortCriteria<PurchaseInvoiceSortField> criteria) =>
      applyQueryAndLoad(state.query.withSort(criteria));

  Future<void> onSaved({required bool isNew}) => reloadAfterMutation(
    isNew ? PagedMutationKind.created : PagedMutationKind.updated,
  );
}
