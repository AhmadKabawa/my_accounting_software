import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/portal_cart_models.dart';
import '../../domain/portal_cart_repository.dart';
import '../../domain/portal_common.dart';
import '../../domain/portal_product_models.dart';
import '../localization/portal_cart_keys.dart';
import 'portal_cart_state.dart';

class PortalCartCubit extends Cubit<PortalCartState> {
  PortalCartCubit(this.branchId, this.repository)
    : super(PortalCartState(uuid: newPortalCartUuid()));

  final int branchId;
  final PortalCartRepository repository;
  static final maxQuantity = Decimal.fromInt(9999);

  void reset() {
    if (!isClosed && !state.busy)
      emit(PortalCartState(uuid: newPortalCartUuid()));
  }

  void select(PortalCustomer? value) {
    if (!isClosed && state.editable)
      emit(state.edit(customer: value, clear: value == null));
  }

  void note(String value) {
    if (!isClosed && state.editable) emit(state.edit(note: value));
  }

  bool add(PortalProductDetails product, PortalVariant variant) {
    if (isClosed ||
        !state.editable ||
        !variant.selectable ||
        !product.variants.contains(variant))
      return false;
    final id = variant.variantId;
    final existing = state.items.where((l) => l.variantId == id).firstOrNull;
    if (existing != null) return adjust(existing, increase: true);
    if (state.items.length >= 200) return _limit();
    final color = product.colors
        .where((c) => c.productColorId == variant.productColorId)
        .firstOrNull;
    final size = product.sizes
        .where((s) => s.sizeId == variant.sizeId)
        .firstOrNull;
    emit(
      state.edit(
        currency: product.currency,
        items: [
          ...state.items,
          PortalCartLine(
            variantId: id,
            productId: product.id,
            productName: product.name,
            sku: variant.sku,
            color: color?.name,
            size: size?.name,
            imageUrl:
                color?.imageUrls.firstOrNull ?? product.images.firstOrNull?.url,
            seenUnitPrice: variant.price,
            quantity: Decimal.one,
          ),
        ],
      ),
    );
    return true;
  }

  bool _limit() {
    emit(state.progress(error: PortalCartKeys.limit));
    return false;
  }

  bool adjust(PortalCartLine line, {required bool increase}) {
    if (isClosed || !state.editable || !state.items.contains(line))
      return false;
    final next = increase
        ? line.quantity + Decimal.one
        : line.quantity - Decimal.one;
    if (next <= Decimal.zero || next > maxQuantity) return _limit();
    emit(
      state.edit(
        items: [
          for (final old in state.items)
            if (old != line)
              old
            else
              PortalCartLine(
                variantId: line.variantId,
                productId: line.productId,
                productName: line.productName,
                sku: line.sku,
                quantity: next,
                color: line.color,
                size: line.size,
                imageUrl: line.imageUrl,
                seenUnitPrice: line.seenUnitPrice,
                note: line.note,
              ),
        ],
      ),
    );
    return true;
  }

  void remove(PortalCartLine line) {
    if (!isClosed && state.editable && state.items.contains(line)) {
      emit(state.edit(items: state.items.where((l) => l != line).toList()));
    }
  }

  bool _valid(PortalCart server) {
    if (server.uuid == state.uuid && server.branchId == branchId) return true;
    emit(state.progress(error: PortalCartKeys.reconcile, reconcile: true));
    return false;
  }

  void _failure(Failure failure) {
    final error = switch (failure) {
      PortalRuleFailure(reason: PortalReason.customerInvalid) =>
        PortalCartKeys.invalidCustomer,
      PortalRuleFailure(
        reason: PortalReason.cartEmpty ||
            PortalReason.quantityInvalid ||
            PortalReason.variantNotSellable ||
            PortalReason.duplicateItem,
      ) =>
        PortalCartKeys.invalid,
      _ => PortalCartKeys.reconcile,
    };
    emit(
      state.progress(
        error: error,
        reconcile: error == PortalCartKeys.reconcile,
      ),
    );
  }

  Future<void> save({bool send = false}) async {
    if (isClosed || !state.editable || state.items.isEmpty) return;
    emit(state.progress(busy: true));
    if (state.dirty || state.server == null) {
      final result = await repository.saveCart(branchId, state.draft);
      if (isClosed) return;
      result.fold(_failure, (cart) {
        if (_valid(cart)) emit(PortalCartState.saved(cart, busy: send));
      });
      if (!state.busy) return;
    }
    if (!send ||
        (state.status != PortalCartStatus.open &&
            state.status != PortalCartStatus.returned)) {
      emit(state.progress());
      return;
    }
    final result = await repository.sendCart(state.uuid);
    if (isClosed) return;
    result.fold(_failure, (value) {
      if (_valid(value.cart)) {
        emit(PortalCartState.saved(value.cart, warnings: value.warnings));
      }
    });
  }

  Future<void> cancel() async {
    if (isClosed || !state.cancellable) return;
    emit(state.progress(busy: true));
    final result = await repository.cancelCart(state.uuid);
    if (isClosed) return;
    result.fold(_failure, (value) {
      if (_valid(value)) emit(PortalCartState.saved(value));
    });
  }

  /// A lost response never triggers an automatic resend. The caller confirms
  /// discarding edits before replacing a version by the server's copy.
  Future<void> load(String uuid) async {
    if (isClosed || state.busy) return;
    final prior = state;
    emit(
      uuid == prior.uuid
          ? prior.progress(busy: true)
          : PortalCartState(uuid: uuid, busy: true),
    );
    final result = await repository.cart(branchId, uuid);
    if (isClosed) return;
    result.fold(
      (failure) {
        // Only a definitive miss for our unsaved UUID allows repeating creation.
        final absent =
            failure is NotFoundFailure && state.server == null && state.dirty;
        emit(state.progress(error: failure.messageKey, reconcile: !absent));
      },
      (value) {
        if (_valid(value)) emit(PortalCartState.saved(value));
      },
    );
  }
}
