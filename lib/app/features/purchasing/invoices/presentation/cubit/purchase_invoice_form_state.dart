import 'package:equatable/equatable.dart';

import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import '../../domain/purchase_invoice_form.dart';
import '../../domain/purchase_invoice_reference_data.dart';

sealed class PurchaseInvoiceFormState extends Equatable {
  const PurchaseInvoiceFormState();

  @override
  List<Object?> get props => const [];
}

class PurchaseInvoiceFormLoading extends PurchaseInvoiceFormState {
  const PurchaseInvoiceFormLoading();
}

/// Denied, unloadable or not editable: [messageKey] says which.
class PurchaseInvoiceFormUnavailable extends PurchaseInvoiceFormState {
  const PurchaseInvoiceFormUnavailable(this.messageKey);

  final AppKey messageKey;

  @override
  List<Object?> get props => [messageKey];
}

class PurchaseInvoiceFormReady extends PurchaseInvoiceFormState {
  const PurchaseInvoiceFormReady({
    required this.form,
    this.baseCurrency,
    this.dirty = false,
    this.saving = false,
    this.blocked = false,
    this.messageKey,
    this.manualRate = false,
    this.rateDate,
  });

  final PurchaseInvoiceForm form;
  final PurchaseCurrencyOption? baseCurrency;
  final bool dirty;
  final bool saving;

  /// The last write may have reached the server: never write again from here.
  final bool blocked;
  final AppKey? messageKey;

  /// False: the rate follows the latest approved one. True: typed by the user
  /// or already stored with the draft, and never overwritten silently.
  final bool manualRate;

  /// Date of the approved rate in use; null when manual or unknown.
  final DateTime? rateDate;

  bool get isBaseCurrency => form.currency?.id == baseCurrency?.id;

  bool get canSave => !saving && !blocked && form.toDraft() != null;

  PurchaseInvoiceFormReady copyWith({
    PurchaseInvoiceForm? form,
    PurchaseCurrencyOption? baseCurrency,
    bool? dirty,
    bool? saving,
    bool? blocked,
    AppKey? Function()? messageKey,
    bool? manualRate,
    DateTime? Function()? rateDate,
  }) => PurchaseInvoiceFormReady(
    form: form ?? this.form,
    baseCurrency: baseCurrency ?? this.baseCurrency,
    dirty: dirty ?? this.dirty,
    saving: saving ?? this.saving,
    blocked: blocked ?? this.blocked,
    messageKey: messageKey == null ? this.messageKey : messageKey(),
    manualRate: manualRate ?? this.manualRate,
    rateDate: rateDate == null ? this.rateDate : rateDate(),
  );

  @override
  List<Object?> get props => [
    form,
    baseCurrency,
    dirty,
    saving,
    blocked,
    messageKey,
    manualRate,
    rateDate,
  ];
}
