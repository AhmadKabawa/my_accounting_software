import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import '../../domain/product_quick_setup.dart';

enum ProductQuickSetupStatus { loading, ready, saving, review, failed }

class ProductQuickSetupState extends Equatable {
  const ProductQuickSetupState({
    required this.status,
    this.setup,
    this.priceListId,
    this.price = '',
    this.cost = '',
    this.failure,
  });

  final ProductQuickSetupStatus status;
  final ProductQuickSetup? setup;
  final int? priceListId;
  final String price;
  final String cost;
  final Failure? failure;

  ProductQuickPriceList? get priceList =>
      setup?.priceLists.where((list) => list.id == priceListId).firstOrNull;

  bool get hasInput => price.isNotEmpty || cost.isNotEmpty;
  Decimal? get priceAmount => switch (priceList?.currency) {
    final currency? => _amount(price, currency.decimals, positive: true),
    null => null,
  };
  Decimal? get costAmount => switch (setup?.baseCurrency) {
    final currency? => _amount(cost, currency.decimals),
    null => null,
  };

  bool get canFinish =>
      status == ProductQuickSetupStatus.ready &&
      setup?.canFinish == true &&
      priceAmount != null &&
      costAmount != null;

  static Decimal? _amount(String input, int decimals, {bool positive = false}) {
    final text = input.trim();
    if (text.length > 30 || !RegExp(r'^\d+(?:\.\d+)?$').hasMatch(text))
      return null;
    final value = Decimal.tryParse(text);
    if (value == null ||
        value < Decimal.zero ||
        (positive && value == Decimal.zero)) {
      return null;
    }
    return value.scale <= decimals ? value : null;
  }

  @override
  List<Object?> get props => [status, setup, priceListId, price, cost, failure];
}

class ProductQuickSetupCubit extends Cubit<ProductQuickSetupState> {
  ProductQuickSetupCubit(
    this._repository, {
    required this.productId,
    required this.branchId,
  }) : super(
         const ProductQuickSetupState(status: ProductQuickSetupStatus.loading),
       );

  final ProductQuickSetupRepository _repository;
  final int productId;
  final int branchId;
  bool _requestPending = false;

  Future<void> load() async {
    if (_requestPending || isClosed) return;
    _requestPending = true;
    final previous = state;
    emit(_state(ProductQuickSetupStatus.loading));
    try {
      final result = await _repository.load(productId, branchId);
      if (isClosed) return;
      result.fold(
        (failure) => emit(
          _state(
            previous.status == ProductQuickSetupStatus.review
                ? ProductQuickSetupStatus.review
                : ProductQuickSetupStatus.failed,
            failure: failure,
          ),
        ),
        _show,
      );
    } finally {
      _requestPending = false;
    }
  }

  void _show(ProductQuickSetup value) {
    final existing = value.priceLists
        .where((list) => list.id == state.priceListId)
        .firstOrNull;
    final selected =
        existing ??
        value.priceLists.where((list) => list.isDefault).firstOrNull ??
        (value.priceLists.length == 1 ? value.priceLists.single : null);
    final listChanged = state.priceListId != null && existing == null;
    emit(
      ProductQuickSetupState(
        status: ProductQuickSetupStatus.ready,
        setup: value,
        priceListId: selected?.id,
        price: value.complete || listChanged ? '' : state.price,
        cost: value.complete ? '' : state.cost,
      ),
    );
  }

  void chooseList(int? id) {
    if (state.status != ProductQuickSetupStatus.ready) return;
    emit(
      ProductQuickSetupState(
        status: state.status,
        setup: state.setup,
        priceListId: id,
        cost: state.cost,
      ),
    );
  }

  void setPrice(String value) {
    if (state.status == ProductQuickSetupStatus.ready) {
      emit(_state(state.status, price: value));
    }
  }

  void setCost(String value) {
    if (state.status == ProductQuickSetupStatus.ready) {
      emit(_state(state.status, cost: value));
    }
  }

  Future<void> finish(String reason) async {
    if (_requestPending || !state.canFinish || isClosed) return;
    _requestPending = true;
    final submission = state;
    emit(_state(ProductQuickSetupStatus.saving));
    try {
      final result = await _repository.finish(
        productId: productId,
        branchId: branchId,
        variantIds: submission.setup!.variantIds,
        priceListId: submission.priceListId!,
        price: submission.priceAmount!,
        cost: submission.costAmount!,
        reason: reason,
      );
      if (isClosed) return;
      result.fold(
        (failure) =>
            emit(_state(ProductQuickSetupStatus.review, failure: failure)),
        (setup) {
          if (setup.complete) {
            _show(setup);
          } else {
            emit(_state(ProductQuickSetupStatus.review));
          }
        },
      );
    } finally {
      _requestPending = false;
    }
  }

  ProductQuickSetupState _state(
    ProductQuickSetupStatus status, {
    String? price,
    String? cost,
    Failure? failure,
  }) => ProductQuickSetupState(
    status: status,
    setup: state.setup,
    priceListId: state.priceListId,
    price: price ?? state.price,
    cost: cost ?? state.cost,
    failure: failure,
  );
}
