import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/domain/sales_repository.dart';
import 'package:accounting_software/app/features/sales/domain/sales_return.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';

final class SalesReturnState extends Equatable {
  const SalesReturnState({
    this.items = const {},
    this.method,
    this.submitting = false,
    this.retryRequired = false,
    this.error,
    this.posted,
  });

  final Map<int, ReturnSelection> items;
  final RefundMethod? method;
  final bool submitting;
  final bool retryRequired;
  final AppKey? error;
  final PostedSalesReturn? posted;

  bool get dirty => posted == null && (items.isNotEmpty || method != null);
  bool get locked => submitting || retryRequired || posted != null;

  @override
  List<Object?> get props => [
    items,
    method,
    submitting,
    retryRequired,
    error,
    posted,
  ];
}

final class SalesReturnCubit extends Cubit<SalesReturnState> {
  SalesReturnCubit(this.repository, this.context)
    : super(const SalesReturnState());

  final SalesRepository repository;
  final SalesReturnContext context;
  SalesReturnRequest? _pending;

  Money get estimate => returnEstimate(context, state.items.values);

  bool get hasRemaining =>
      context.lines.any((line) => line.remaining > Decimal.zero);

  AppKey? blocked(RefundMethod method) => switch (method) {
    RefundMethod.credit when context.invoice.customerId == null =>
      SalesKeys.noCustomer,
    RefundMethod.cash when context.sessionId == null => SalesKeys.noShift,
    RefundMethod.cash when context.blockedReasons.contains('NO_CASH_ACCOUNT') =>
      SalesKeys.noCashAccount,
    RefundMethod.cash when state.items.isNotEmpty && !estimate.isPositive =>
      SalesKeys.noCashAmount,
    RefundMethod.cash
        when !context.cashLimit.isPositive || estimate > context.cashLimit =>
      SalesKeys.overCashLimit,
    _ => null,
  };

  AppKey? get validation {
    if (context.blockedReasons.contains('ACCOUNTING_POLICY')) {
      return SalesKeys.accountingPolicy;
    }
    if (context.warehouseId == null) return SalesKeys.noWarehouse;
    for (final item in state.items.values) {
      if (item.restock &&
          item.condition != ReturnCondition.sellable &&
          !context.hasDamagedWarehouse) {
        return SalesKeys.noDamagedWarehouse;
      }
    }
    if (state.items.values.any((item) => item.reason.trim().isEmpty)) {
      return SalesKeys.requiredReasons;
    }
    return state.method == null ? null : blocked(state.method!);
  }

  bool get canSubmit =>
      state.retryRequired ||
      (!state.locked &&
          state.items.isNotEmpty &&
          state.method != null &&
          validation == null);

  void choose(RefundMethod method) {
    if (!state.locked && blocked(method) == null) {
      emit(SalesReturnState(items: state.items, method: method));
    }
  }

  ReturnSelection _selection(ReturnableLine line, Decimal quantity) {
    final old = state.items[line.id];
    return (
      saleItemId: line.id,
      quantity: quantity,
      condition: old?.condition ?? ReturnCondition.sellable,
      reason: old?.reason ?? '',
      restock: old?.restock ?? true,
    );
  }

  void quantity(ReturnableLine line, Decimal quantity) {
    if (state.locked) return;
    if (quantity > line.remaining) quantity = line.remaining;
    final items = {...state.items};
    if (quantity <= Decimal.zero) {
      items.remove(line.id);
    } else {
      items[line.id] = _selection(line, quantity);
    }
    emit(
      SalesReturnState(items: Map.unmodifiable(items), method: state.method),
    );
  }

  void details(
    ReturnSelection item, {
    ReturnCondition? condition,
    String? reason,
    bool? restock,
  }) {
    if (state.locked || !state.items.containsKey(item.saleItemId)) return;
    final latest = state.items[item.saleItemId]!;
    emit(
      SalesReturnState(
        items: Map.unmodifiable({
          ...state.items,
          item.saleItemId: (
            saleItemId: item.saleItemId,
            quantity: latest.quantity,
            condition: condition ?? latest.condition,
            reason: reason ?? latest.reason,
            restock: restock ?? latest.restock,
          ),
        }),
        method: state.method,
      ),
    );
  }

  void all() {
    if (state.locked) return;
    emit(
      SalesReturnState(
        items: Map.unmodifiable({
          for (final line in context.lines)
            if (line.remaining > Decimal.zero)
              line.id: _selection(line, line.remaining),
        }),
        method: state.method,
      ),
    );
  }

  void scan(String value) {
    if (state.locked) return;
    for (final line in context.lines) {
      final current = state.items[line.id]?.quantity ?? Decimal.zero;
      if (line.barcodes.contains(value) &&
          current + Decimal.one <= line.remaining) {
        quantity(line, current + Decimal.one);
        return;
      }
    }
    emit(
      SalesReturnState(
        items: state.items,
        method: state.method,
        error: SalesKeys.barcodeUnavailable,
      ),
    );
  }

  void discard() {
    if (state.submitting) return;
    _pending = null;
    emit(const SalesReturnState());
  }

  Future<void> post() async {
    if (state.submitting || !canSubmit) return;
    final request = _pending ??= SalesReturnRequest(
      id: SalesReturnRequest.newId(),
      saleId: context.invoice.saleId,
      warehouseId: context.warehouseId!,
      method: state.method!,
      sessionId: state.method == RefundMethod.cash ? context.sessionId : null,
      currencyId: context.invoice.currency.currencyId,
      selections: state.items.values,
    );
    final items = state.items;
    emit(
      SalesReturnState(items: items, method: request.method, submitting: true),
    );
    final result = await repository.submit(request);
    if (isClosed) return;
    result.fold(
      (failure) {
        final uncertain =
            failure is NetworkFailure ||
            failure is UnexpectedFailure ||
            failure is ServerFailure;
        if (!uncertain) _pending = null;
        emit(
          SalesReturnState(
            items: items,
            method: request.method,
            retryRequired: uncertain,
            error: uncertain ? SalesKeys.pendingRetry : _error(failure),
          ),
        );
      },
      (posted) {
        _pending = null;
        emit(SalesReturnState(posted: posted));
      },
    );
  }

  AppKey _error(Failure failure) => switch (failure.messageKey) {
    ErpErrorKeys.docBadTransition => SalesKeys.alreadyPosted,
    ErpErrorKeys.currencyMismatch => SalesKeys.currencyMismatch,
    ErpErrorKeys.docLinkMismatch => SalesKeys.unavailableSale,
    ErpErrorKeys.invalidState => SalesKeys.invalidReturn,
    final key => key,
  };
}
