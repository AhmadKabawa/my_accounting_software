import 'purchase_invoice_form_state.dart';

/// Keeps one unsaved new invoice while the user leaves to create a missing
/// product or supplier. In memory only, and only for the same user.
class PurchaseInvoiceFormStash {
  String? _userId;
  PurchaseInvoiceFormReady? _state;
  String? _copyFrom;

  void keep(
    String userId,
    PurchaseInvoiceFormReady state, {
    String? copyFrom,
  }) {
    _userId = userId;
    _state = state;
    _copyFrom = copyFrom;
  }

  PurchaseInvoiceFormReady? take(String userId, {String? copyFrom}) {
    if (_userId == userId && _copyFrom != copyFrom) return null;
    final state = _userId == userId ? _state : null;
    _userId = null;
    _state = null;
    _copyFrom = null;
    return state;
  }
}
