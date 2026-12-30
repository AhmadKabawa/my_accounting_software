import 'package:accounting_software/app/core/contracts/purchasing/purchase_proposal.dart';

import '../../domain/purchase_invoice.dart';
import 'purchase_invoice_form_state.dart';

typedef StashedPurchaseInvoice = ({
  PurchaseInvoiceFormReady state,
  PurchaseInvoice? savedInvoice,
  String? copyFrom,
  PurchaseProposal? proposal,
});

/// Holds one unfinished invoice during catalog navigation for its owner.
class PurchaseInvoiceFormStash {
  String? _userId;
  StashedPurchaseInvoice? _draft;

  void keep(
    String userId,
    PurchaseInvoiceFormReady state, {
    PurchaseInvoice? savedInvoice,
    String? copyFrom,
    PurchaseProposal? proposal,
  }) {
    _userId = userId;
    _draft = (
      state: state,
      savedInvoice: savedInvoice,
      copyFrom: copyFrom,
      proposal: proposal,
    );
  }

  StashedPurchaseInvoice? take(
    String userId, {
    int? invoiceId,
    String? copyFrom,
    PurchaseProposal? proposal,
  }) {
    final draft = _draft;
    if (_userId == userId &&
        draft != null &&
        (draft.state.form.invoiceId != invoiceId ||
            draft.copyFrom != copyFrom ||
            (proposal != null && draft.proposal != proposal))) {
      return null;
    }
    _draft = null;
    final sameUser = _userId == userId;
    _userId = null;
    return sameUser ? draft : null;
  }
}
