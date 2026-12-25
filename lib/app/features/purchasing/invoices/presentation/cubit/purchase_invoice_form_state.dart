import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:equatable/equatable.dart';

import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import '../../domain/approved_exchange_rate.dart';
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
    this.fxQuote,
    this.fxFailure,
    this.fxLoading = false,
    this.dirty = false,
    this.saving = false,
    this.blocked = false,
    this.messageKey,
    this.manualRate = false,
  });

  final PurchaseInvoiceForm form;
  final PurchaseCurrencyOption? baseCurrency;
  final ApprovedExchangeRate? fxQuote;
  final Failure? fxFailure;

  bool get missingApprovedRate =>
      fxFailure?.messageKey == ErpErrorKeys.transferRateInvalid;

  final bool fxLoading;
  final bool dirty;
  final bool saving;

  /// The last write may have reached the server: never write again from here.
  final bool blocked;
  final AppKey? messageKey;
  final bool manualRate;

  bool get isBaseCurrency => form.currency?.id == baseCurrency?.id;
  DateTime? get rateDate => fxQuote?.rateDate;

  bool get canSave =>
      !saving &&
      !blocked &&
      !fxLoading &&
      form.toDraft(
            baseCurrencyId: baseCurrency?.id,
            approvedRate: fxQuote,
            allowUnreferencedManual: missingApprovedRate,
          ) !=
          null;

  PurchaseInvoiceFormReady copyWith({
    PurchaseInvoiceForm? form,
    PurchaseCurrencyOption? baseCurrency,
    ApprovedExchangeRate? Function()? fxQuote,
    Failure? Function()? fxFailure,
    bool? fxLoading,
    bool? dirty,
    bool? saving,
    bool? blocked,
    AppKey? Function()? messageKey,
    bool? manualRate,
  }) => PurchaseInvoiceFormReady(
    form: form ?? this.form,
    baseCurrency: baseCurrency ?? this.baseCurrency,
    fxQuote: fxQuote == null ? this.fxQuote : fxQuote(),
    fxFailure: fxFailure == null ? this.fxFailure : fxFailure(),
    fxLoading: fxLoading ?? this.fxLoading,
    dirty: dirty ?? this.dirty,
    saving: saving ?? this.saving,
    blocked: blocked ?? this.blocked,
    messageKey: messageKey == null ? this.messageKey : messageKey(),
    manualRate: manualRate ?? this.manualRate,
  );

  @override
  List<Object?> get props => [
    form,
    baseCurrency,
    fxQuote,
    fxFailure,
    fxLoading,
    dirty,
    saving,
    blocked,
    messageKey,
    manualRate,
  ];
}
