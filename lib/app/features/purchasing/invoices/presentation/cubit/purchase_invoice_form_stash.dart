import 'purchase_invoice_form_state.dart';

/// Keeps one unsaved new invoice while the user leaves to create a missing
/// product or supplier. In memory only, and only for the same user.
class PurchaseInvoiceFormStash {
  String? _userId;
  PurchaseInvoiceFormReady? _state;

  void keep(String userId, PurchaseInvoiceFormReady state) {
    _userId = userId;
    _state = state;
  }

  PurchaseInvoiceFormReady? take(String userId) {
    final state = _userId == userId ? _state : null;
    _userId = null;
    _state = null;
    return state;
  }
}
