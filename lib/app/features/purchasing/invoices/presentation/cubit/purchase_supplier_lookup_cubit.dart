import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_repository.dart';

class PurchaseSupplierLookupState extends Equatable {
  const PurchaseSupplierLookupState({
    this.search = '',
    this.items = const [],
    this.page = 1,
    this.hasMore = false,
    this.loading = false,
    this.failure,
  });

  final String search;
  final List<PurchaseSupplierOption> items;
  final int page;
  final bool hasMore;
  final bool loading;
  final Failure? failure;

  @override
  List<Object?> get props => [
    search,
    items,
    page,
    hasMore,
    loading,
    failure,
  ];
}

class PurchaseSupplierLookupCubit
    extends Cubit<PurchaseSupplierLookupState> {
  PurchaseSupplierLookupCubit({
    required PurchaseInvoiceReferenceRepository repository,
    required bool Function() canRead,
  }) : _repository = repository,
       _canRead = canRead,
       super(const PurchaseSupplierLookupState());

  final PurchaseInvoiceReferenceRepository _repository;
  final bool Function() _canRead;
  Timer? _timer;
  int _request = 0;

  bool get canRead => _canRead();

  Future<void> load({bool append = false}) async {
    if (append && (state.loading || !state.hasMore)) return;
    _timer?.cancel();

    final request = ++_request;
    final search = state.search;
    final previous = append ? state.items : <PurchaseSupplierOption>[];
    final previousPage = state.page;
    final previousHasMore = state.hasMore;
    final page = append ? previousPage + 1 : 1;
    emit(PurchaseSupplierLookupState(
      search: search,
      items: previous,
      page: page,
      hasMore: append && previousHasMore,
      loading: true,
    ));

    if (!canRead) {
      emit(PurchaseSupplierLookupState(
        search: search,
        failure: const PermissionFailure(),
      ));
      return;
    }

    final result = await _repository.suppliers(
      search: search,
      page: page,
      includeInactive: true,
    );
    if (isClosed || request != _request) return;
    if (!canRead) {
      emit(PurchaseSupplierLookupState(
        search: search,
        failure: const PermissionFailure(),
      ));
      return;
    }

    result.fold(
      (failure) => emit(PurchaseSupplierLookupState(
        search: search,
        items: previous,
        page: previousPage,
        hasMore: append && previousHasMore,
        failure: failure,
      )),
      (data) => emit(PurchaseSupplierLookupState(
        search: search,
        items: List.unmodifiable([...previous, ...data.items]),
        page: page,
        hasMore: data.hasNextPage,
      )),
    );
  }

  void search(String value) {
    if (value == state.search && !state.loading) return;
    _timer?.cancel();
    ++_request;
    emit(PurchaseSupplierLookupState(search: value, loading: true));
    _timer = Timer(const Duration(milliseconds: 300), () => load());
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
